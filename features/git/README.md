# features/git/

**Projects**: every git repo in one place. Super+G opens a small list of
your repos; Enter opens one in a big window where you commit, push, pull,
stage, switch branches and handle stashes without a terminal.

| File | What it does |
|---|---|
| `GitProjects.qml` | All state and actions ("ctl"), both windows, IPC `git` |
| `RepoPicker.qml` | The small window: the repo list |
| `RepoView.qml` | The big window: header, sidebar, sections, **every key** |
| `ChangesSection.qml` | 1 · changed files (staged / not staged) + Commit, Stash, Discard |
| `CommitsSection.qml` | 2 · commits (not pushed / on GitHub), Push up to here, Add to / Undo last |
| `BranchesSection.qml` | 3 · branches: Switch, Merge into current, Delete, New branch |
| `StashSection.qml` | 4 · stashes: Pop, Apply, Delete |
| `DiffView.qml` | The diff on the right (file, commit or stash) |
| `CommitDialog.qml` | The commit box: message, Push after commit, Add to last commit |
| `NameDialog.qml` | Asks for a name (new branch, stash) |
| `ConfirmDialog.qml` | "Are you sure?" before discard / delete / merge |
| `ActionMenu.qml` | The ⋯ menu (also `?`): every action with its key |
| `AccountDialog.qml` | Switch account (`i`): which GitHub account pushes this repo |
| `RepoForm.qml` | New repo / Publish to GitHub |
| `GitButton.qml` | One button with its key |
| `git.py` | Finds the repos and runs `git` and `gh`; prints JSON |

## Layout

```
Super+G                      Enter
┌ Projects ──────────┐       ┌ ← Projects  quickshell  git-window ▾  ↑2 to push   Fetch Pull Push ⋯ ┐
│ Type to search     │  ──▶  │ 1 Changes   3 │ Staged · 2            │ the diff of the selected   │
│ quickshell  ●3 ↑2  │       │ 2 Commits  ↑2 │ ● M GitProjects.qml   │ file / commit / stash      │
│ nvim           ↓1  │       │ 3 Branches  3 │ Not staged · 1        │                            │
│ notes           ✓  │       │ 4 Stashes   0 │ ○ A RepoView.qml      │                            │
└────────────────────┘       │   Neovim    v │ [ Commit 2 staged  c ]│                            │
                             └───────────────┴───────────────────────┴────────────────────────────┘
```

Sizes are at the top of `GitProjects.qml`: `pickerWidth`, `pickerHeightShare`,
`repoWidthShare`, `repoHeightShare`. The split between list and diff is
`listShare` in the section files.

## Keys

**The repo list (small window)**

| Key | Does |
|---|---|
| type | search |
| ↑ ↓ | pick a repo |
| Enter | open it |
| Alt+N | new repo |
| Alt+R | refresh (fetch, for the ↑ ↓ counts) |
| Esc | clear the search, then close |

**The repo window**: ↑ ↓ (or j k) only move inside the open section, so
you can't change repo by mistake. Esc goes back to the list.

| Key | Everywhere |
|---|---|
| 1 2 3 4 / Tab | Changes · Commits · Branches · Stashes |
| c | commit (opens the commit box) |
| f / p / P | fetch / pull / push |
| n | new branch |
| i | switch account (which GitHub account pushes this repo) |
| e / x | add to last commit / undo last commit (only while it isn't pushed) |
| v / o / g | open in Neovim / the folder / GitHub |
| u | publish to GitHub (repos that aren't there yet) |
| ? or . | the ⋯ menu with every action |
| → or Enter | into the diff to scroll (↑ ↓ PgUp PgDn), Esc / ← back |
| Esc | back to the repo list |

| Section | Keys |
|---|---|
| Changes | Space stage / unstage · a stage / unstage all · d discard file · D discard all · s stash |
| Commits | Enter push up to here (↑ commits) |
| Branches | Enter switch · m merge into current · d delete · D delete even if not merged |
| Stashes | Enter pop · a apply · d delete · s stash |

**The commit box**: Enter commit, Ctrl+P push after commit (off every
time), Ctrl+E add to last commit, Esc cancel. A failed commit keeps the
message.

## Use it

Control Menu › Trigger › System tools › Projects, or a keybind:

```lua
hl.bind("SUPER + G", hl.dsp.exec_cmd("qs ipc call git toggle"), { description = "Projects" })
```

Open a repo directly: `qs ipc call git openRepo ~/Projects/demo`.

## Which repos it shows

- **Normal repos** (`.git` inside the folder) in `~/Projects`, two levels deep.
- **Repos with their history in its own folder**, like `qsgit` and `nvimgit`
  (`~/.shell-git` for `~/.config/quickshell`, `~/.nvim-git` for `~/.config/nvim`).

Change both in `state/git.json` (created when you make a new repo of the
second kind):

```json
{
  "roots": ["~/Projects", "~/School"],
  "separate": [
    { "name": "quickshell", "gitDir": "~/.shell-git", "workTree": "~/.config/quickshell" },
    { "name": "nvim", "gitDir": "~/.nvim-git", "workTree": "~/.config/nvim" }
  ]
}
```

## Accounts (several GitHub accounts)

Each GitHub account gets its own SSH key and a **Host alias** in
`~/.ssh/config`; a repo uses an account through its remote address
(`git@github-school:me/repo.git`). So every repo remembers its account and
you never switch globally.

1. A key per account, and its `.pub` added on that account
   (GitHub › Settings › SSH and GPG keys):
   ```bash
   ssh-keygen -t ed25519 -C "teashopmanager" -f ~/.ssh/id_ed25519_teashop
   cat ~/.ssh/id_ed25519_teashop.pub
   ```
2. An alias in `~/.ssh/config`:
   ```
   Host github-teashop
       HostName github.com
       User git
       IdentityFile ~/.ssh/id_ed25519_teashop
       IdentitiesOnly yes
   ```
3. In Projects: open the repo, press **i**, pick the account, Enter.
   Projects checks that the account can reach the repo before it changes
   anything; if it can't, the repo keeps its account and the reason shows.
   **t** in the list tests a key (shows which GitHub user it belongs to).

The header shows the account (`teashopmanager ▾`). **⚠ No login (HTTPS)**
(also in the repo list) means the repo uses an https address without a
saved login: pushing fails until you pick an account with **i**.

A key with a password needs ssh-agent, because Projects can't ask:

```bash
systemctl --user enable --now ssh-agent
echo 'export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"' >> ~/.zshrc
ssh-add ~/.ssh/id_ed25519_teashop
```

New repo and Publish use `gh`, so they create the repo on the account gh
is logged in as (`gh auth status`, `gh auth switch`).

## Staging

The dot in front of a file: **●** staged, **◐** partly staged, **○** not.
Space (or a click on the dot) stages or unstages the file, `a` all of them.
When something is staged, Commit takes only the staged files (the button
says "Commit 2 staged files"); with nothing staged it takes everything.
During a merge it always takes everything. Add to last commit follows the
same rule.

## Commits that aren't pushed

A commit is saved on your computer first; **push** sends it to GitHub.
Commits (2) lists the unpushed ones under *Not pushed yet*. **Push up to
here** (Enter on the commit, or its button) sends that commit and the ones
before it and keeps the later ones local.

## Stash and discard

- **Stash** (`s`) puts your changes away (new files too) so you can switch
  branch or pull; it asks for an optional name. **Pop** brings them back
  and removes the stash, **Apply** keeps a copy.
- **Discard** goes back to the last commit, for one file (`d`) or all (`D`).
  New files are deleted. It asks first. Ignored files, like `state/`, are
  never touched.

## Undo, amend and merge

- **Undo last commit** and **Add to last commit** only work while the last
  commit is not pushed (changing a pushed one would need a force push).
- **Merge** (`m` in Branches) takes another branch into the one you're on.
  With conflicts a banner shows the files (marked **U**): fix them in
  Neovim (`v`) and commit, or **Abort merge**.

## New repo

Alt+N in the list. Pick a folder, a name, private or public, and the kind:

- **Normal**: `.git` inside the folder. For projects.
- **History in its own folder**: `~/.<name>-git`, like `qsgit`. For config
  folders (picked by itself for folders in `~/.config`). The alias, e.g.
  `alias hyprgit='...'`, is copied to the clipboard: paste it into `~/.zshrc`.

It makes the first commit, creates the repo on GitHub and pushes.

## Needs

`git`, `github-cli` logged in (`gh auth login`) for New repo and Publish,
`kitty` and `nvim` for `v`.

## Notes

- Pull is `--ff-only`: it never makes a merge by surprise. If it can't,
  commit or stash first.
- Switching branch with uncommitted changes that clash fails with git's
  message; commit or stash first.
- Commit uses your git name and email (`git config --global user.name ...`).
