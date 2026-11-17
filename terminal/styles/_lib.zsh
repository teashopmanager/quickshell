# _lib.zsh - shared helpers for the terminal styles' prompt.zsh files
# ------------------------------------------------------------
# Sourced once from ~/.zshrc before every styles/<id>/prompt.zsh:
#   source ~/.config/quickshell/terminal/styles/_lib.zsh
#   for f in ~/.config/quickshell/terminal/styles/*/prompt.zsh(N); do source $f; done
#
# ADD A STYLE WITH ITS OWN PROMPT: write styles/<id>/prompt.zsh with a precmd
# hook that starts with   _qs_style_is <id> || return   and sets PROMPT.
# It is picked up by the loop above; ~/.zshrc doesn't change.
#
# Gives every prompt:
#   _qs_style_is <id>   true when that terminal style is chosen
#   _qs_took            seconds the last command ran ("" under 2 s)
#   _qs_branch          the git branch or short commit ("" outside git)
#   _qs_esc <text>      the text with % doubled, safe inside PROMPT

zmodload zsh/datetime 2>/dev/null
autoload -Uz add-zsh-hook

typeset -g _QS_KITTY=~/.config/kitty/quickshell-theme.conf
typeset -g _qs_started=""
typeset -g _qs_took=""

# The style KittyTheme.qml wrote into the kitty theme file ("# Style: <id>").
_qs_style_is() {
  local line
  [[ -r $_QS_KITTY ]] || return 1
  while IFS= read -r line; do
    if [[ $line == '# Style: '* ]]; then
      [[ ${line#'# Style: '} == $1 ]]
      return
    fi
  done < $_QS_KITTY
  return 1
}

_qs_branch() {
  command git symbolic-ref --short HEAD 2>/dev/null || command git rev-parse --short HEAD 2>/dev/null
}

_qs_esc() {
  print -r -- ${1//\%/%%}
}

_qs_lib_preexec() {
  _qs_started=$EPOCHREALTIME
}

# Runs first among the precmd hooks, so every prompt can read _qs_took.
_qs_lib_precmd() {
  _qs_took=""
  [[ -n $_qs_started ]] || return
  local seconds=$(( ${EPOCHREALTIME%.*} - ${_qs_started%.*} ))
  _qs_started=""
  if (( seconds >= 60 )); then
    _qs_took="$(( seconds / 60 ))m$(( seconds % 60 ))s"
  elif (( seconds >= 2 )); then
    _qs_took="${seconds}s"
  fi
}

add-zsh-hook preexec _qs_lib_preexec
add-zsh-hook precmd _qs_lib_precmd
