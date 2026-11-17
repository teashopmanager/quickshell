# prompt.zsh - the Pride terminal style
# ------------------------------------------------------------
# Every part of the prompt in the next color of the rainbow:
#   λ red · folder orange · git yellow · status green · time blue · ❯ magenta
# The colors come from the Quickshell theme: the terminal's own colors
# (red, yellow, green, blue, magenta) and "orange" from theme.json. Switch theme
# and the next prompt follows.
#
# Active only when the terminal style is "pride" (Control Menu › Style ›
# Terminal); the other styles keep their own prompt. Sourced from ~/.zshrc
# AFTER quickshell-prompt.zsh, so it runs last and wins for "pride".
#
# CHANGE IT: edit "parts" in _qs_pride_precmd (text, then color name).
# Color names: red orange yellow green blue magenta cyan, or any key
# from "terminal" / "extra" in theme.json.

autoload -Uz add-zsh-hook

typeset -g _QS_DIR=~/.config/quickshell
typeset -g _QS_KITTY=~/.config/kitty/quickshell-theme.conf
typeset -gA _qs_pride_colors
typeset -g _qs_pride_theme=""

# The style kitty was told about: "# Style: <id>" in its theme file.
_qs_pride_style() {
  local line
  [[ -r $_QS_KITTY ]] || return
  while IFS= read -r line; do
    if [[ $line == '# Style: '* ]]; then
      print -r -- ${line#'# Style: '}
      return
    fi
  done < $_QS_KITTY
}

# Loads the theme's colors (name -> #rrggbb), once per theme switch.
_qs_pride_load() {
  local id key value
  id=$(command sed -n 's/.*"theme"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' $_QS_DIR/state/appearance.json 2>/dev/null | head -1)
  id=${${(L)id}// /-}
  [[ -n $id && $id == $_qs_pride_theme ]] && return
  _qs_pride_theme=$id
  _qs_pride_colors=()
  [[ -r $_QS_DIR/themes/$id/theme.json ]] || return
  # Every "name": "#rrggbb" pair; the first one of a name wins
  # ("terminal" comes before "extra" in theme.json).
  for key value in $(command grep -oE '"[A-Za-z]+"[[:space:]]*:[[:space:]]*"#[0-9A-Fa-f]{6}"' $_QS_DIR/themes/$id/theme.json \
      | command sed -E 's/^"([A-Za-z]+)"[^#]*(#[0-9A-Fa-f]{6})"$/\1 \2/'); do
    [[ -z ${_qs_pride_colors[$key]} ]] && _qs_pride_colors[$key]=$value
  done
}

# A color for %K{} / %F{}.
# The 16 terminal colors ARE the theme's colors (KittyTheme.qml writes
# them), so those names use the color number and match the theme exactly.
# Other names (orange, background, ...) use the hex from theme.json.
_qs_pride_color() {
  case $1 in
    black) print 0 ;; red) print 1 ;; green) print 2 ;; yellow) print 3 ;;
    blue) print 4 ;; magenta) print 5 ;; cyan) print 6 ;; white) print 7 ;;
    brightBlack) print 8 ;; brightRed) print 9 ;; brightGreen) print 10 ;;
    brightYellow) print 11 ;; brightBlue) print 12 ;; brightMagenta) print 13 ;;
    brightCyan) print 14 ;; brightWhite) print 15 ;;
    *)
      local hex=${_qs_pride_colors[$1]}
      if [[ -n $hex ]]; then
        print -r -- $hex
      elif [[ $1 == orange ]]; then
        print 9
      else
        print 0
      fi
      ;;
  esac
}

_qs_pride_precmd() {
  local exit_code=$?
  [[ $(_qs_pride_style) == pride ]] || return
  _qs_pride_load

  local branch status_text dark git_glyph=$'\ue0a0'
  branch=$(command git symbolic-ref --short HEAD 2>/dev/null || command git rev-parse --short HEAD 2>/dev/null)
  (( exit_code )) && status_text="✗ $exit_code" || status_text="✓"
  # Text on the colored parts: the theme's background.
  dark=$(_qs_pride_color background)

  # The parts: text, then color name. Empty parts are left out.
  local -a parts
  parts=(
    "λ"                                      red
    "%~"                                     orange
    "${branch:+$git_glyph ${branch//\%/%%}}"  yellow
    "$status_text"                           green
    "%D{%H:%M}"                              blue
  )

  local out="" text color="" i first=1
  for (( i = 1; i <= ${#parts}; i += 2 )); do
    text=${parts[i]}
    [[ -z $text ]] && continue
    color=$(_qs_pride_color ${parts[i+1]})
    # Round cap before the first part.
    if (( first )); then
      out+="%F{$color}"$''
      first=0
    fi
    out+="%K{$color}%F{$dark} $text "
  done
  # Round cap after the last part, then the magenta arrow.
  out+="%k%F{$color}"$''"%f %F{$(_qs_pride_color magenta)}❯%f "

  PROMPT=$out
  RPROMPT=""
}

add-zsh-hook precmd _qs_pride_precmd
