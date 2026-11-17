# terminal/

Makes the terminal (kitty + zsh) follow the shell. The **shape** (padding,
cursor, prompt) lives here; the **colors** come from the theme. Change the
theme or the style and every open kitty window changes at once.

```
KittyTheme.qml        writes ~/.config/kitty/quickshell-theme.conf and reloads kitty
TerminalStyle.qml     reads the styles below, saves the choice
qmldir
styles/
├── _default.jsonc    every setting and its default
├── _lib.zsh          helpers for the prompt.zsh files (style check, git branch, time)
└── <id>/style.jsonc  one folder per style (label, icon, padding, cursor)
    <id>/prompt.zsh   optional: the style's own prompt
```

## Styles

aurora, classic, elements, fire, parrot, pill, powerline, pride, retro,
rule, zen. Pick one in Control Menu › Style › Terminal.

Four have their own prompt file (`aurora`, `elements`, `fire`, `pride`);
the rest are drawn by `qs_theme_prompt` in `~/.config/zsh/quickshell-prompt.zsh`.

## Set up (once)

**kitty**: add this line at the **end** of `~/.config/kitty/kitty.conf`:

```
include quickshell-theme.conf
```

**zsh**: add these lines at the end of `~/.zshrc` (after oh-my-zsh, if you use it):

```zsh
source ~/.config/zsh/quickshell-prompt.zsh
source ~/.config/quickshell/terminal/styles/_lib.zsh
for f in ~/.config/quickshell/terminal/styles/*/prompt.zsh(N); do source $f; done
```

`quickshell-prompt.zsh` lives outside this folder (in `~/.config/zsh/`), so
copy it from your machine if you set this up somewhere new.

## How the two halves stay in sync

1. You pick a style or theme.
2. `KittyTheme.qml` writes `quickshell-theme.conf` with the colors, padding,
   cursor, font, and the lines `# Style: <id>`, `# Icon:` and `# IconColor:`.
3. kitty reloads it (SIGUSR1).
4. zsh reads the same file before each prompt and draws the matching prompt
   with the theme's icon.

## Add a style

```sh
cp -r ~/.config/quickshell/terminal/styles/pill ~/.config/quickshell/terminal/styles/mine
```

Edit `mine/style.jsonc` (only what differs from `_default.jsonc`). For the
prompt, either:

- add `mine` to the `case` in `qs_theme_prompt` (`~/.config/zsh/quickshell-prompt.zsh`), or
- give it its own `mine/prompt.zsh` (copy `fire/prompt.zsh`): a precmd hook
  that starts with `_qs_style_is mine || return` and sets `PROMPT`. The loop
  in `~/.zshrc` loads it by itself.

It shows up in Control Menu › Style › Terminal.

Helpers from `_lib.zsh` for your prompt:

| Helper | Gives |
|---|---|
| `_qs_style_is <id>` | true when that style is chosen |
| `_qs_branch` | the git branch or short commit (empty outside git) |
| `_qs_took` | how long the last command ran (empty under 2 s) |
| `_qs_esc <text>` | the text made safe inside `PROMPT` |

## Colors

`"terminal"` in `themes/<id>/theme.json`, every key optional:

```
foreground background cursor selection
black red green yellow blue magenta cyan white
brightBlack brightRed brightGreen brightYellow brightBlue brightMagenta brightCyan brightWhite
```

A color the theme gives is used exactly. A missing one is built from the
theme's shell colors and made readable on the background. Any other key
(e.g. `url_color`) goes to kitty as it is. The prompt's icon is `"icon"`
(and `"iconColor"`) in the same file.

## Settings (`state/terminal.json`)

| Key | Meaning |
|---|---|
| `style` | the chosen style (Style › Terminal) |
| `opacity` | background transparency, 30–100 |
| `fontSize` | kitty font size in pt (leave out to keep kitty's own) |
| `followFont` | use the shell's font in kitty |
| `contrast` | minimum readability of built colors (WCAG ratio, default 4.5) |

## Notes

- Never write `local path` in a prompt function: in zsh, `path` is tied to
  `$PATH`. Use another name.
- `int()` in zsh needs `zmodload zsh/mathfunc`.
- Prompt changes need a new shell (`exec zsh`); kitty colors change at once.
