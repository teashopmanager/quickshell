# features/git/

The **Projects** window: every git repo in one place. Commit, push, pull,
switch branches and create new GitHub repos without a terminal.

| File | What it does |
|---|---|
| `GitProjects.qml` | The window, keys and IPC `git` (toggle, open, close) |
| `GitButton.qml` | One button with its key (header and under the message) |
| `git.py` | Finds the repos and runs `git` and `gh`; prints JSON |

## Layout

```
┌ repos ─────┬ name  branch ▾  ↑2 to push · me/repo   Fetch  Pull  Push  Neovim  Folder  ┐
│ demo  ●2 ↑5│ Changes · 2 · 1 staged     │ the diff of the selected file             │
│ notes    ✓ │ ● M a.txt                  │ (or of a commit: Alt+C, then →)           │
│ ...        │ ○ A c.txt                  │                                           │
│            │ Commit message             │                                           │
│            │ Commit and push · Commit…  │                                           │
│            ├────────────────────────────┴───────────────────────────────────────────┤
│            │ Commits ↑5 · Branches 2 · Stashes 0      (Alt+1 / 2 / 3)               │
└────────────┴────────────────────────────────────────────────────────────────────────┘
```

Sizes are at the top of `GitProjects.qml`: `widthShare`, `heightShare`
(share of the screen), `listWidth`, `filesWidth` (pixels) and
`bottomShare` (height of the bottom panel).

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

## Use it

Control Menu › Trigger › System tools › Projects, or a keybind:

```lua
hl.bind("SUPER + G", hl.dsp.exec_cmd("qs ipc call git toggle"), { description = "Projects" })
```

| Keys | Does |
|---|---|
| type | search the repos |
| ↑ ↓ | pick a repo |
| Tab | write a commit message |
| Enter (in the message) | commit: the staged files if some are staged, else everything |
| Ctrl+Enter (in the message) | commit and push |
| → | into the changed files: ↑ ↓ pick (the diff follows), Space stage / unstage, A stage / unstage all, Enter or → scroll the diff, Del discard that file, ← back. With the mouse: click a file for its diff, click its dot to stage it, its Discard button shows on hover |
| Alt+C | all commits: ↑ ones aren't pushed yet; Enter pushes up to the picked one, → shows what it changed |
| Alt+1 / 2 / 3 | bottom panel: Commits / Branches / Stashes (click a row to open it) |
| Alt+V | Neovim in the repo, in kitty (conflicts, bigger edits) |
| Alt+S | stash the changes (the message field, if filled, names the stash) |
| Alt+Z | your stashes: Enter pop, A apply, Del delete |
| Alt+D | discard all changes (asks first) |
| Alt+E | add the changes to the last commit (and change its message, if you wrote one) |
| Alt+X | undo the last commit; its changes stay so you can commit again |
| Alt+B | branches: Enter switch, Ctrl+N (or the New branch button) makes a new one, Alt+M merge into the current branch, Alt+D delete (Alt+Shift+D even if not merged) |
| Alt+L / Alt+P | pull / push |
| Alt+N | new repo |
| Alt+U | publish a local repo to GitHub |
| Alt+O / Alt+G | open the folder / the GitHub page |
| Alt+R | refresh (also fetches, for the ↑ ↓ counts) |
| Esc | one step back: diff › changes › list (clears the search) › close |

## New repo

Pick a folder, a name, private or public, and the kind:

- **Normal**: `.git` inside the folder. For projects.
- **History in its own folder**: `~/.<name>-git`, like `qsgit`. For config
  folders (picked by itself for folders in `~/.config`). The alias, e.g.
  `alias hyprgit='...'`, is copied to the clipboard: paste it into `~/.zshrc`.

It makes the first commit, creates the repo on GitHub and pushes.

## Commits that aren't pushed

A commit is saved on your computer first; **push** sends it to GitHub.
You can make several commits and push later. Push sends every unpushed
commit on the branch at once. **Push up to here** (Alt+C, or the button
on a commit) sends that commit and the ones before it, and keeps the
later ones local, so you can push the first of two commits but not the
second. The panel lists the unpushed commits under *Not pushed yet*.

## Staging

The dot in front of a file: **●** staged, **◐** partly staged, **○** not.
Space (or a click on the dot) stages or unstages the file, A does all of
them. When something is staged, Commit takes only the staged files (the
button says "Commit 2 staged"); with nothing staged it takes everything,
like before. During a merge it always takes everything. Add to last commit
follows the same rule.

## Stash and discard

- **Stash** puts your changes away (new files too) so you can switch
  branch or pull, and bring them back later. **Pop** brings them back and
  removes the stash, **Apply** keeps a copy in the list.
- **Discard** goes back to the last commit, for one file or all of them.
  New files are deleted. It asks first, because it can't be undone (stash
  instead if you're not sure). Ignored files, like `state/`, are never
  touched.

## With the mouse

- Click a changed file to see its diff (green added, red removed). Its
  **Discard** button shows when you hover it.
- Hover an unpushed commit (under *Not pushed yet*, or in Alt+C) for
  **Push up to here**.
- Hover a branch in the branch picker for **Merge into …** and **Delete**;
  **New branch** is at the top of the picker.
- Every action is also a button under the commit message.

## Undo, amend and merge

- **Undo last commit** and **Add to last commit** only show while the last
  commit is not pushed. Changing a pushed commit would need a force push,
  which can throw away work on GitHub.
- **Merge** takes another branch into the one you're on. With conflicts a
  banner shows the files (marked **U**): fix them in your editor and
  commit, or **Abort merge** to go back.
- **Delete** refuses a branch whose commits aren't merged anywhere;
  Alt+Shift+D deletes it anyway.

## Needs

`git`, and `github-cli` logged in (`gh auth login`) for New repo and Publish.
`kitty` and `nvim` for Alt+V.

## Notes

- Pull is `--ff-only`: it never makes a merge by surprise. If it can't,
  commit or stash first, or merge in a terminal.
- Switching branch with uncommitted changes that clash fails with git's
  message; commit first.
- Commit uses your git name and email (`git config --global user.name ...`).
