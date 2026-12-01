#!/usr/bin/env python3
"""
git.py
------------------------------------------------------------
Backend for the Projects window (GitProjects.qml): finds your git
repositories and runs git and gh on them. Every command prints one JSON
object.

USAGE:
    git.py list [--fetch]               every project with branch and changes
    git.py show <id>                    changed files, branches, recent commits
    git.py commit <id> <message> [--push] [--all]
                                        only the staged files if some are
                                        staged, else everything (--all: always)
    git.py push <id>
    git.py pull <id>
    git.py switch <id> <branch>         local, or a remote branch to track
    git.py newbranch <id> <name>        create and switch to a new branch
    git.py create <folder> <name> <private|public> <separate|normal>
                                        (the folder is made if it's missing)
    git.py publish <id> <name> <private|public>   a local repo to GitHub
    git.py discard <id> [path]          undo changes in one file, or all of them
    git.py stash <id> [message]         put the changes away (new files too)
    git.py stashapply <id> <ref> [--pop]  bring a stash back (--pop also removes it)
    git.py stashdrop <id> <ref>         delete a stash
    git.py diff <id> <path>             the changed lines of one file
    git.py commitdiff <id> <hash>       what one commit changed (every file)
    git.py stashdiff <id> <ref>         what a stash holds
    git.py stage <id> [path]            stage one file, or all of them
    git.py unstage <id> [path]          unstage one file, or all of them
    git.py pushto <id> <hash>           push up to that commit (it and the ones
                                        before it), keep the later ones local
    git.py undo <id>                    undo the last commit, keep its changes
    git.py amend <id> [message] [--push]  add the changes to the last commit
                                        (only the staged ones, if some are staged)
    git.py deletebranch <id> <branch> [--force]
    git.py merge <id> <branch>          merge a branch into the current one
    git.py abortmerge <id>              give up a merge with conflicts
    git.py accounts                     the GitHub accounts (Host aliases in ~/.ssh/config)
    git.py testaccount <alias>          ssh -T: which GitHub user the key belongs to
    git.py setaccount <id> <alias>      push / pull this repo with that account

WHERE PROJECTS COME FROM (state/git.json, all optional):
    "roots":    folders searched for normal repos (default ["~/Projects"]),
                two levels deep
    "separate": repos whose history lives in its own folder (like qsgit):
                [{"name": "quickshell", "gitDir": "~/.shell-git",
                  "workTree": "~/.config/quickshell"}]
                Without the file, ~/.shell-git and ~/.nvim-git are used
                when they exist. "create ... separate" adds to this list.

HOW TO MODIFY:
- ANOTHER FOLDER TO SEARCH: add it to "roots" in state/git.json.
- ANOTHER ACTION: a function below plus a line in COMMANDS, then a
  button in GitProjects.qml.

NOTE:
- An id is the project's work tree path.
- Errors come back as {"ok": false, "error": "..."}; the window shows them.
- Pull is --ff-only, so it never makes merge commits by surprise.
- Commit and amend take only the staged files when some are staged (like
  lazygit), else everything. During a merge they always take everything.
- Discard never touches ignored files (state/, wallpapers, ...).
- Undo and amend refuse a commit that is already pushed (that would need
  a force push, which can lose work on GitHub).
- ACCOUNTS: one Host alias per GitHub account in ~/.ssh/config, e.g.
      Host github-school
          HostName github.com
          User git
          IdentityFile ~/.ssh/id_ed25519_school
          IdentitiesOnly yes
  A repo uses an account through its remote: git@github-school:me/repo.git.
  setaccount (i in the repo window) rewrites the remote and checks that the account can reach the
  repo (else it changes nothing). The GitHub user name of each alias is
  cached in state/git.json "accounts".
- ssh never asks anything (BatchMode): a key with a password needs
  ssh-agent, or push / fetch fail with the reason.
"""

import json
import os
import re
import subprocess
import sys

HOME = os.path.expanduser("~")
STATE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "state", "git.json")
SSH_CONFIG = os.path.join(HOME, ".ssh", "config")
DEFAULT_SEPARATE = [
    {"name": "quickshell", "gitDir": "~/.shell-git", "workTree": "~/.config/quickshell"},
    {"name": "nvim", "gitDir": "~/.nvim-git", "workTree": "~/.config/nvim"},
]


def expand(path):
    return os.path.normpath(os.path.expanduser(path))


def short(path):
    return path.replace(HOME, "~", 1) if path.startswith(HOME) else path


def out(data):
    print(json.dumps(data))
    sys.exit(0)


def fail(message):
    out({"ok": False, "error": message.strip() or "failed"})


# ---- settings ----------------------------------------------------------

def load_settings():
    try:
        with open(STATE, encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        data = {}
    data.setdefault("roots", ["~/Projects"])
    if "separate" not in data:
        data["separate"] = [s for s in DEFAULT_SEPARATE if os.path.isdir(expand(s["gitDir"]))]
    return data


def save_settings(data):
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)
        f.write("\n")


# ---- running git -------------------------------------------------------

def projects():
    """Every project: {id, name, kind, workTree, gitDir}."""
    settings = load_settings()
    found = {}
    for s in settings["separate"]:
        work = expand(s["workTree"])
        found[work] = {"id": work, "name": s.get("name") or os.path.basename(work), "kind": "separate",
                       "workTree": work, "gitDir": expand(s["gitDir"])}
    for root in settings["roots"]:
        root = expand(root)
        if not os.path.isdir(root):
            continue
        candidates = [root] + [os.path.join(root, d) for d in sorted(os.listdir(root))]
        for path in list(candidates):
            if os.path.isdir(path) and path != root and not os.path.exists(os.path.join(path, ".git")):
                # One level deeper, e.g. ~/Projects/school/lab1.
                try:
                    candidates += [os.path.join(path, d) for d in sorted(os.listdir(path))]
                except OSError:
                    pass
        for path in candidates:
            if os.path.exists(os.path.join(path, ".git")) and path not in found:
                found[path] = {"id": path, "name": os.path.basename(path), "kind": "normal",
                               "workTree": path, "gitDir": os.path.join(path, ".git")}
    return list(found.values())


def find(project_id):
    for p in projects():
        if p["id"] == project_id:
            return p
    fail("Unknown project: " + project_id)


def git_args(p):
    if p["kind"] == "separate":
        return ["git", "--git-dir=" + p["gitDir"], "--work-tree=" + p["workTree"]]
    return ["git", "-C", p["workTree"]]


def run(cmd, cwd=None, check=True, timeout=60):
    env = dict(os.environ, GIT_TERMINAL_PROMPT="0", LC_ALL="C")
    # No password / host key questions: there is no terminal to answer them.
    env.setdefault("GIT_SSH_COMMAND", "ssh -o BatchMode=yes")
    try:
        result = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout, env=env)
    except subprocess.TimeoutExpired:
        if check:
            fail("Timed out: " + " ".join(cmd[:4]))
        return subprocess.CompletedProcess(cmd, 1, "", "timed out")
    if check and result.returncode != 0:
        fail(result.stderr or result.stdout)
    return result


def git(p, *args, check=True, timeout=60):
    # Run from the work tree so relative paths work for both kinds.
    return run(git_args(p) + list(args), cwd=p["workTree"], check=check, timeout=timeout)


def parse_remote(url):
    """-> (kind, host, path): kind is "https", "ssh" or "" (unknown).
    https://github.com/me/repo.git, git@github-school:me/repo.git,
    ssh://git@github.com/me/repo"""
    m = re.match(r"^https?://(?:[^@/]+@)?([^/:]+)(?::\d+)?/(.+?)(?:\.git)?/?$", url)
    if m:
        return "https", m.group(1), m.group(2)
    m = re.match(r"^ssh://(?:[^@/]+@)?([^/:]+)(?::\d+)?/(.+?)(?:\.git)?/?$", url) or \
        re.match(r"^(?:[^@/:]+@)?([^/:]+):(?!/)(.+?)(?:\.git)?/?$", url)
    if m:
        return "ssh", m.group(1), m.group(2)
    return "", "", ""


_HOSTS = None


def github_hosts():
    """Host aliases in ~/.ssh/config that go to github.com:
    [{"alias", "identity"}], "github.com" itself first (the default key)."""
    global _HOSTS
    if _HOSTS is not None:
        return _HOSTS
    entries = []
    current = None
    try:
        with open(SSH_CONFIG, encoding="utf-8") as f:
            lines = f.read().splitlines()
    except OSError:
        lines = []
    for raw in lines:
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = re.split(r"[\s=]+", line, maxsplit=1)
        key, value = parts[0].lower(), (parts[1].strip() if len(parts) > 1 else "")
        if key == "host":
            current = {"names": value.split(), "hostname": "", "identity": ""}
            entries.append(current)
        elif key == "match":
            current = None
        elif current is not None and key == "hostname":
            current["hostname"] = value
        elif current is not None and key == "identityfile" and not current["identity"]:
            current["identity"] = value
    hosts = [{"alias": "github.com", "identity": "default key"}]
    for e in entries:
        for name in e["names"]:
            if any(c in name for c in "*?!"):
                continue
            if name == "github.com":
                if e["identity"]:
                    hosts[0]["identity"] = short(expand(e["identity"]))
            elif e["hostname"].lower() == "github.com":
                hosts.append({"alias": name, "identity": short(expand(e["identity"])) if e["identity"] else ""})
    _HOSTS = hosts
    return hosts


def github_slug(url):
    """Any GitHub remote (also via a Host alias) -> me/repo, else ""."""
    kind, host, path = parse_remote(url)
    aliases = {h["alias"] for h in github_hosts()}
    if (kind == "https" and host == "github.com") or (kind == "ssh" and host in aliases):
        return path
    return ""


def account_info(p, remote):
    """Which account the repo pushes with:
    {"kind": "ssh", "alias", "login"} / {"kind": "https", "login": bool} / {"kind": ""}"""
    kind, host, _ = parse_remote(remote)
    if kind == "ssh" and github_slug(remote):
        login = load_settings().get("accounts", {}).get(host, "")
        return {"kind": "ssh", "alias": host, "login": login}
    if kind == "https" and host == "github.com":
        helper = git(p, "config", "--get-urlmatch", "credential.helper", "https://github.com", check=False).stdout.strip()
        return {"kind": "https", "alias": "", "login": "", "hasLogin": helper != ""}
    return {"kind": "", "alias": "", "login": ""}


def summary(p, fetch=False):
    info = dict(p, path=short(p["workTree"]))
    if fetch:
        git(p, "fetch", "--quiet", "--prune", check=False, timeout=20)
    branch = git(p, "symbolic-ref", "--short", "-q", "HEAD", check=False).stdout.strip()
    info["branch"] = branch or git(p, "rev-parse", "--short", "HEAD", check=False).stdout.strip() or "–"
    status = git(p, "status", "--porcelain", "-uall", check=False).stdout
    info["changed"] = len([line for line in status.splitlines() if line.strip()])
    counts = git(p, "rev-list", "--left-right", "--count", "HEAD...@{upstream}", check=False)
    ahead = behind = 0
    if counts.returncode == 0 and counts.stdout.split():
        ahead, behind = (int(x) for x in counts.stdout.split()[:2])
    info["ahead"], info["behind"] = ahead, behind
    info["upstream"] = counts.returncode == 0
    remote = git(p, "remote", "get-url", "origin", check=False).stdout.strip()
    info["remote"] = remote
    info["github"] = github_slug(remote)
    info["account"] = account_info(p, remote)
    info["hasCommits"] = git(p, "rev-parse", "-q", "--verify", "HEAD", check=False).returncode == 0
    info["merging"] = git(p, "rev-parse", "-q", "--verify", "MERGE_HEAD", check=False).returncode == 0
    return info


def head_pushed(p):
    """True when the last commit is already on a remote branch."""
    return bool(git(p, "branch", "-r", "--contains", "HEAD", check=False).stdout.strip())


# ---- commands ----------------------------------------------------------

def cmd_list(args):
    fetch = "--fetch" in args
    items = [summary(p, fetch) for p in projects()]
    items.sort(key=lambda i: (i["changed"] == 0 and i["ahead"] == 0 and i["behind"] == 0, i["name"].lower()))
    out({"ok": True, "projects": items})


def cmd_show(args):
    p = find(args[0])
    files = []
    numstat = {}
    if git(p, "rev-parse", "-q", "--verify", "HEAD", check=False).returncode == 0:
        for line in git(p, "diff", "HEAD", "--numstat", check=False).stdout.splitlines():
            parts = line.split("\t")
            if len(parts) == 3:
                numstat[parts[2]] = (parts[0], parts[1])
    for line in git(p, "status", "--porcelain", "-uall", check=False).stdout.splitlines():
        if len(line) < 4:
            continue
        code, path = line[:2], line[3:]
        if " -> " in path:
            path = path.split(" -> ", 1)[1]
        conflict = code in ("UU", "AA", "DD", "AU", "UA", "DU", "UD")
        letter = "U" if conflict else "?" if code == "??" else (code.strip() or "M")[0]
        added, removed = numstat.get(path, ("", ""))
        # X = the staged side, Y = the work tree side (git status --porcelain).
        staged = not conflict and code[0] in "MADRCT"
        unstaged = conflict or code == "??" or code[1] in "MDT"
        files.append({"status": {"?": "A"}.get(letter, letter), "path": path, "added": added, "removed": removed,
                      "staged": staged, "unstaged": unstaged})
    local = [b for b in git(p, "for-each-ref", "--format=%(refname:short)", "refs/heads", check=False).stdout.split() if b]
    remote = [b for b in git(p, "for-each-ref", "--format=%(refname:short)", "refs/remotes", check=False).stdout.split()
              if b and not b.endswith("/HEAD") and b.split("/", 1)[-1] not in local]
    fmt = "%h\x1f%s\x1f%cr"

    def commits(*rev):
        found = []
        for line in git(p, "log", "--format=" + fmt, *rev, check=False).stdout.splitlines():
            parts = line.split("\x1f")
            if len(parts) == 3:
                found.append({"hash": parts[0], "subject": parts[1], "when": parts[2]})
        return found

    log = commits("-30")
    # Commits on this branch that no remote has yet, newest first. Only
    # counted when the repo has a remote (a local-only repo pushes nothing).
    has_remote = git(p, "remote", check=False).stdout.strip() != ""
    unpushed = commits("-50", "HEAD", "--not", "--remotes") if log and has_remote else []
    stashes = []
    for line in git(p, "stash", "list", "--format=%gd\x1f%s\x1f%cr", check=False).stdout.splitlines():
        parts = line.split("\x1f")
        if len(parts) == 3:
            # "On main: my message" -> branch and message
            branch, _, message = parts[1].partition(": ")
            stashes.append({"ref": parts[0], "branch": branch.replace("On ", "").replace("WIP on ", ""),
                            "message": message or parts[1], "when": parts[2]})
    has_head = bool(log)
    out({"ok": True, "id": p["id"], "files": files, "branches": {"local": local, "remote": remote}, "log": log,
         "stashes": stashes, "unpushed": unpushed,
         "merging": git(p, "rev-parse", "-q", "--verify", "MERGE_HEAD", check=False).returncode == 0,
         "conflicts": len([f for f in files if f["status"] == "U"]),
         "staged": len([f for f in files if f["staged"]]),
         "headPushed": has_head and head_pushed(p),
         "current": git(p, "symbolic-ref", "--short", "-q", "HEAD", check=False).stdout.strip()})


def staged_only(p, args):
    """True when commit/amend should take only the staged files."""
    if "--all" in args:
        return False
    if git(p, "rev-parse", "-q", "--verify", "MERGE_HEAD", check=False).returncode == 0:
        # A merge commit needs every fixed file.
        return False
    return git(p, "diff", "--cached", "--quiet", check=False).returncode == 1


def cmd_commit(args):
    p = find(args[0])
    message = args[1].strip() if len(args) > 1 else ""
    if not message:
        fail("Write a commit message first")
    only_staged = staged_only(p, args)
    if not only_staged:
        git(p, "add", "-A")
    if not git(p, "diff", "--cached", "--quiet", check=False).returncode:
        fail("Nothing to commit")
    count = len(git(p, "diff", "--cached", "--name-only", check=False).stdout.split("\n")) - 1
    done = "Committed %d staged file%s" % (count, "" if count == 1 else "s") if only_staged else "Committed"
    git(p, "commit", "-m", message)
    if "--push" in args and git(p, "remote", "get-url", "origin", check=False).returncode != 0:
        out({"ok": True, "message": done + " (not on GitHub yet: Publish to push)"})
    if "--push" in args:
        push(p)
        out({"ok": True, "message": done + " and pushed"})
    out({"ok": True, "message": done})


def push(p):
    branch = git(p, "symbolic-ref", "--short", "HEAD").stdout.strip()
    has_upstream = git(p, "rev-parse", "--abbrev-ref", "@{upstream}", check=False).returncode == 0
    if has_upstream:
        git(p, "push", timeout=120)
    else:
        if git(p, "remote", "get-url", "origin", check=False).returncode != 0:
            fail("No GitHub repo yet: use Publish")
        git(p, "push", "-u", "origin", branch, timeout=120)


def cmd_push(args):
    push(find(args[0]))
    out({"ok": True, "message": "Pushed"})


def cmd_pull(args):
    p = find(args[0])
    result = git(p, "pull", "--ff-only", check=False, timeout=120)
    if result.returncode != 0:
        fail(result.stderr + "\nPull can't fast-forward: commit or stash your changes first, or merge in a terminal.")
    out({"ok": True, "message": "Up to date" if "up to date" in result.stdout.lower() else "Pulled"})


def cmd_switch(args):
    p, branch = find(args[0]), args[1]
    if "/" in branch and git(p, "show-ref", "--verify", "-q", "refs/remotes/" + branch, check=False).returncode == 0:
        local = branch.split("/", 1)[1]
        git(p, "switch", "-c", local, "--track", branch)
        out({"ok": True, "message": "Switched to " + local})
    git(p, "switch", branch)
    out({"ok": True, "message": "Switched to " + branch})


def cmd_newbranch(args):
    p, name = find(args[0]), args[1].strip()
    if not name:
        fail("Write a branch name")
    git(p, "switch", "-c", name)
    out({"ok": True, "message": "Created " + name})


def gh_create(name, visibility):
    result = run(["gh", "repo", "create", name, "--" + visibility], check=False, timeout=60)
    if result.returncode != 0:
        fail(result.stderr + "\n(Is gh logged in? Run: gh auth login)")
    url = run(["gh", "repo", "view", name, "--json", "sshUrl", "-q", ".sshUrl"]).stdout.strip()
    if not url:
        fail("Created the repo but couldn't read its address")
    return url


def first_commit(p):
    git(p, "add", "-A")
    if git(p, "diff", "--cached", "--quiet", check=False).returncode:
        git(p, "commit", "-m", "Initial commit")
    git(p, "branch", "-M", "main")


def cmd_create(args):
    folder, name, visibility, kind = expand(args[0]), args[1].strip(), args[2], args[3]
    if visibility not in ("private", "public") or kind not in ("separate", "normal"):
        fail("Usage: create <folder> <name> <private|public> <separate|normal>")
    if not name:
        fail("Write a name for the repo")
    if os.path.exists(folder) and not os.path.isdir(folder):
        fail(short(folder) + " is a file, not a folder")
    if kind == "normal" and os.path.exists(os.path.join(folder, ".git")):
        fail("Already a git repo: use Publish")
    git_dir = os.path.join(folder, ".git") if kind == "normal" else os.path.join(HOME, "." + name + "-git")
    if kind == "separate" and os.path.exists(git_dir):
        fail(short(git_dir) + " already exists")
    # A new folder is made; an empty one gets a README so there is
    # something for the first commit.
    os.makedirs(folder, exist_ok=True)
    if not [f for f in os.listdir(folder) if f != ".git"]:
        with open(os.path.join(folder, "README.md"), "w", encoding="utf-8") as f:
            f.write("# " + name + "\n")
    if kind == "normal":
        p = {"id": folder, "name": name, "kind": "normal", "workTree": folder, "gitDir": git_dir}
        run(["git", "init", "-q", "-b", "main", folder])
    else:
        p = {"id": folder, "name": name, "kind": "separate", "workTree": folder, "gitDir": git_dir}
        run(["git", "init", "-q", "--bare", "-b", "main", git_dir])
        git(p, "config", "status.showUntrackedFiles", "no")
        settings = load_settings()
        settings["separate"].append({"name": name, "gitDir": short(git_dir), "workTree": short(folder)})
        save_settings(settings)
    first_commit(p)
    url = gh_create(name, visibility)
    git(p, "remote", "add", "origin", url)
    git(p, "push", "-u", "origin", "main", timeout=180)
    alias = ""
    if kind == "separate":
        alias = "alias %sgit='git --git-dir=$HOME/.%s-git --work-tree=%s'" % (name, name, short(folder).replace("~", "$HOME", 1))
    out({"ok": True, "message": "Created " + (github_slug(url) or name), "alias": alias})


def cmd_publish(args):
    p, name, visibility = find(args[0]), args[1].strip(), args[2]
    if git(p, "remote", "get-url", "origin", check=False).returncode == 0:
        fail("Already on GitHub")
    if not git(p, "rev-parse", "-q", "--verify", "HEAD", check=False).returncode == 0:
        first_commit(p)
    url = gh_create(name or p["name"], visibility)
    git(p, "remote", "add", "origin", url)
    branch = git(p, "symbolic-ref", "--short", "HEAD").stdout.strip()
    git(p, "push", "-u", "origin", branch, timeout=180)
    out({"ok": True, "message": "Published " + (github_slug(url) or name or p["name"])})


def cmd_discard(args):
    p = find(args[0])
    path = args[1] if len(args) > 1 and args[1] else ""
    has_head = git(p, "rev-parse", "-q", "--verify", "HEAD", check=False).returncode == 0
    if path:
        status = git(p, "status", "--porcelain", "-uall", "--", path, check=False).stdout
        if status.startswith("??") or (status.startswith("A") and not has_head):
            # A new file: discarding it means removing it.
            git(p, "rm", "-q", "--cached", "--ignore-unmatch", "--", path, check=False)
            target = os.path.join(p["workTree"], path)
            if os.path.isfile(target):
                os.remove(target)
        else:
            git(p, "restore", "--source=HEAD", "--staged", "--worktree", "--", path)
        out({"ok": True, "message": "Discarded " + os.path.basename(path)})
    if not has_head:
        fail("No commits yet: nothing to go back to")
    git(p, "reset", "-q", "--hard", "HEAD")
    # New files that aren't ignored (clean never touches ignored ones without -x).
    git(p, "clean", "-q", "-fd")
    out({"ok": True, "message": "Discarded all changes"})


def cmd_stash(args):
    p = find(args[0])
    message = args[1].strip() if len(args) > 1 else ""
    if not git(p, "status", "--porcelain", "-uall", check=False).stdout.strip():
        fail("Nothing to stash")
    cmd = ["stash", "push", "--include-untracked"]
    if message:
        cmd += ["-m", message]
    git(p, *cmd)
    out({"ok": True, "message": "Stashed" + (": " + message if message else "")})


def cmd_stashapply(args):
    p, ref = find(args[0]), args[1]
    pop = "--pop" in args
    result = git(p, "stash", "pop" if pop else "apply", ref, check=False)
    if result.returncode != 0:
        fail(result.stderr + "\nIt clashes with your changes: commit or stash them first.")
    out({"ok": True, "message": ("Popped " if pop else "Applied ") + ref})


def cmd_stashdrop(args):
    p, ref = find(args[0]), args[1]
    git(p, "stash", "drop", ref)
    out({"ok": True, "message": "Deleted " + ref})


def cmd_diff(args):
    p, path = find(args[0]), args[1]
    status = git(p, "status", "--porcelain", "-uall", "--", path, check=False).stdout
    has_head = git(p, "rev-parse", "-q", "--verify", "HEAD", check=False).returncode == 0
    if status.startswith("??") or not has_head:
        # A new file: every line is added.
        result = git(p, "diff", "--no-index", "--no-color", "--", "/dev/null", path, check=False)
    else:
        result = git(p, "diff", "--no-color", "HEAD", "--", path, check=False)
    lines = result.stdout.splitlines()
    # Skip the header (diff --git, index, ---, +++); keep from the first @@.
    start = next((i for i, line in enumerate(lines) if line.startswith("@@")), len(lines))
    body = lines[start:start + 3000]
    if not body:
        body = ["(no line changes: binary file, or only its mode changed)"]
    out({"ok": True, "path": path, "lines": body, "truncated": len(lines) - start > 3000})


def cmd_pushto(args):
    p, commit = find(args[0]), args[1]
    branch = git(p, "symbolic-ref", "--short", "HEAD").stdout.strip()
    if git(p, "remote", "get-url", "origin", check=False).returncode != 0:
        fail("No GitHub repo yet: use Publish")
    if git(p, "merge-base", "--is-ancestor", commit, "HEAD", check=False).returncode != 0:
        fail(commit + " isn't on " + branch)
    git(p, "push", "origin", commit + ":refs/heads/" + branch, timeout=120)
    if git(p, "rev-parse", "--abbrev-ref", "@{upstream}", check=False).returncode != 0:
        git(p, "branch", "--set-upstream-to=origin/" + branch, check=False)
    later = git(p, "rev-list", "--count", commit + "..HEAD").stdout.strip()
    out({"ok": True, "message": "Pushed up to " + commit + (" (" + later + " still only here)" if later != "0" else "")})


def cmd_undo(args):
    p = find(args[0])
    if git(p, "rev-parse", "-q", "--verify", "HEAD", check=False).returncode != 0:
        fail("No commits to undo")
    if head_pushed(p):
        fail("The last commit is already pushed. Undoing it would need a force push; make a new commit that fixes it instead.")
    subject = git(p, "log", "-1", "--format=%s").stdout.strip()
    if git(p, "rev-parse", "-q", "--verify", "HEAD~1", check=False).returncode == 0:
        git(p, "reset", "-q", "--soft", "HEAD~1")
    else:
        # The very first commit: forget it, keep the files.
        git(p, "update-ref", "-d", "HEAD")
    git(p, "reset", "-q", check=False)
    out({"ok": True, "message": "Undid “" + subject + "” (the changes are kept)"})


def cmd_amend(args):
    p = find(args[0])
    message = args[1].strip() if len(args) > 1 else ""
    if git(p, "rev-parse", "-q", "--verify", "HEAD", check=False).returncode != 0:
        fail("No commit to change yet")
    if head_pushed(p):
        fail("The last commit is already pushed. Changing it would need a force push; make a new commit instead.")
    if not staged_only(p, args):
        git(p, "add", "-A")
    if message:
        git(p, "commit", "--amend", "-m", message)
    else:
        git(p, "commit", "--amend", "--no-edit")
    if "--push" in args:
        push(p)
        out({"ok": True, "message": "Changed the last commit and pushed"})
    out({"ok": True, "message": "Changed the last commit"})


def cmd_deletebranch(args):
    p, branch = find(args[0]), args[1]
    if branch == git(p, "symbolic-ref", "--short", "-q", "HEAD", check=False).stdout.strip():
        fail("You're on " + branch + ": switch to another branch first")
    result = git(p, "branch", "-D" if "--force" in args else "-d", branch, check=False)
    if result.returncode != 0:
        if "not fully merged" in result.stderr:
            fail(branch + " has commits that aren't merged anywhere. Shift+Del deletes it anyway (they're lost).")
        fail(result.stderr)
    out({"ok": True, "message": "Deleted " + branch})


def cmd_merge(args):
    p, branch = find(args[0]), args[1]
    if git(p, "status", "--porcelain", check=False).stdout.strip():
        fail("Commit or stash your changes before merging")
    result = git(p, "merge", "--no-edit", branch, check=False, timeout=120)
    if result.returncode != 0:
        conflicts = [line[3:] for line in git(p, "status", "--porcelain", check=False).stdout.splitlines()
                     if line[:2] in ("UU", "AA", "DD", "AU", "UA", "DU", "UD")]
        if conflicts:
            fail("Conflicts in " + ", ".join(conflicts[:5]) + (" …" if len(conflicts) > 5 else "")
                 + ". Fix them in your editor and commit, or Abort merge.")
        fail(result.stderr or result.stdout)
    message = "Already up to date" if "Already up to date" in result.stdout else "Merged " + branch
    out({"ok": True, "message": message})


def cmd_abortmerge(args):
    p = find(args[0])
    git(p, "merge", "--abort")
    out({"ok": True, "message": "Merge aborted"})


def cmd_commitdiff(args):
    p, commit = find(args[0]), args[1]
    # A merge shows what it brought in (against the branch it was made on).
    result = git(p, "show", "--no-color", "--diff-merges=first-parent", "--format=%an  ·  %cr%n", commit, check=False)
    if result.returncode != 0:
        fail(result.stderr)
    lines = diff_lines(result.stdout)
    out({"ok": True, "path": commit, "lines": lines[:3000], "truncated": len(lines) > 3000})


def diff_lines(text):
    """git diff/show output -> lines, one "▸ path" line per file."""
    lines = []
    in_header = False
    for line in text.splitlines():
        if line.startswith("diff --git "):
            lines.append("▸ " + line.split(" b/", 1)[-1])
            in_header = True
        elif in_header and not line.startswith("@@"):
            if line.startswith("Binary files"):
                lines.append("(binary file)")
        else:
            in_header = False
            if line == "" and lines and lines[-1] == "":
                continue
            lines.append(line)
    return lines


def cmd_stashdiff(args):
    p, ref = find(args[0]), args[1]
    result = git(p, "stash", "show", "-p", "--include-untracked", "--no-color", ref, check=False)
    if result.returncode != 0:
        # Older git without --include-untracked for show.
        result = git(p, "stash", "show", "-p", "--no-color", ref, check=False)
    if result.returncode != 0:
        fail(result.stderr)
    lines = diff_lines(result.stdout) or ["(empty stash)"]
    out({"ok": True, "path": ref, "lines": lines[:3000], "truncated": len(lines) > 3000})


def cmd_stage(args):
    p = find(args[0])
    path = args[1] if len(args) > 1 and args[1] else ""
    if path:
        git(p, "add", "-A", "--", path)
        out({"ok": True, "message": "Staged " + os.path.basename(path)})
    git(p, "add", "-A")
    out({"ok": True, "message": "Staged everything"})


def cmd_unstage(args):
    p = find(args[0])
    path = args[1] if len(args) > 1 and args[1] else ""
    target = ["--", path] if path else []
    if git(p, "rev-parse", "-q", "--verify", "HEAD", check=False).returncode == 0:
        git(p, "reset", "-q", "HEAD", *target, check=False)
    else:
        # No commits yet: take the files out of the index, keep them on disk.
        git(p, "rm", "-q", "-r", "--cached", "--ignore-unmatch", *(target or ["--", "."]))
    out({"ok": True, "message": "Unstaged " + (os.path.basename(path) if path else "everything")})


def test_alias(alias):
    """-> (login, error). GitHub answers ssh -T with "Hi <login>!"."""
    result = run(["ssh", "-T", "-o", "BatchMode=yes", "-o", "ConnectTimeout=8",
                  "-o", "StrictHostKeyChecking=accept-new", "git@" + alias], check=False, timeout=20)
    text = (result.stderr or "") + (result.stdout or "")
    m = re.search(r"Hi ([\w.-]+)!", text)
    if m:
        # Only the accounts are written (not the defaults load_settings adds).
        try:
            with open(STATE, encoding="utf-8") as f:
                raw = json.load(f)
        except (OSError, ValueError):
            raw = {}
        raw.setdefault("accounts", {})[alias] = m.group(1)
        save_settings(raw)
        return m.group(1), ""
    return "", text.strip() or "no answer from GitHub"


def cmd_accounts(args):
    cached = load_settings().get("accounts", {})
    out({"ok": True, "accounts": [dict(h, login=cached.get(h["alias"], "")) for h in github_hosts()]})


def cmd_testaccount(args):
    login, error = test_alias(args[0])
    if not login:
        fail(args[0] + ": " + error)
    # Not "alias": that key means "a new repo's shell alias" to the window.
    out({"ok": True, "host": args[0], "login": login, "message": args[0] + " is " + login})


def cmd_setaccount(args):
    p, alias = find(args[0]), args[1]
    old = git(p, "remote", "get-url", "origin", check=False).stdout.strip()
    slug = github_slug(old)
    if not slug:
        fail("This repo has no GitHub remote (Publish it first)")
    new = "git@" + alias + ":" + slug + ".git"
    git(p, "remote", "set-url", "origin", new)
    # Can this account reach the repo? If not, put the old remote back.
    check = git(p, "ls-remote", "--heads", "origin", check=False, timeout=25)
    if check.returncode != 0:
        git(p, "remote", "set-url", "origin", old)
        fail("Kept the old account: " + alias + " can't reach " + slug + ".\n" + check.stderr.strip())
    login, _ = test_alias(alias)
    out({"ok": True, "message": slug + " now uses " + (login or alias)})


COMMANDS = {
    "list": cmd_list,
    "show": cmd_show,
    "commit": cmd_commit,
    "push": cmd_push,
    "pull": cmd_pull,
    "switch": cmd_switch,
    "newbranch": cmd_newbranch,
    "create": cmd_create,
    "publish": cmd_publish,
    "discard": cmd_discard,
    "stash": cmd_stash,
    "stashapply": cmd_stashapply,
    "stashdrop": cmd_stashdrop,
    "diff": cmd_diff,
    "pushto": cmd_pushto,
    "undo": cmd_undo,
    "amend": cmd_amend,
    "deletebranch": cmd_deletebranch,
    "merge": cmd_merge,
    "abortmerge": cmd_abortmerge,
    "commitdiff": cmd_commitdiff,
    "stashdiff": cmd_stashdiff,
    "stage": cmd_stage,
    "unstage": cmd_unstage,
    "accounts": cmd_accounts,
    "testaccount": cmd_testaccount,
    "setaccount": cmd_setaccount,
}

if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS:
        fail("Usage: git.py " + "|".join(COMMANDS))
    try:
        COMMANDS[sys.argv[1]](sys.argv[2:])
    except subprocess.TimeoutExpired:
        fail("Timed out (no network?)")
    except IndexError:
        fail("Missing argument for " + sys.argv[1])
