# prompt.zsh - the Fire terminal style
# ------------------------------------------------------------
# Red, orange and yellow segments between flame steps:
#   ▁▂▃ folder · git branch · how long the last command took ▃▂▁
#   »
# The » turns red when the last command failed. The time segment only shows
# when a command took 2 s or more.
#
# Fixed colors (like Pride, not the theme). Active only when the terminal
# style is "fire" (Control Menu › Style › Terminal).
#
# CHANGE IT: the colors in _qs_fire_colors, the parts in _qs_fire_precmd.

typeset -gA _qs_fire_colors=(
  ember   '#A32D2D'
  emberText '#FCEBEB'
  flame   '#D85A30'
  flameText '#4A1B0C'
  spark   '#EF9F27'
  sparkText '#412402'
  fail    '#E24B4A'
)

_qs_fire_precmd() {
  local exit_code=$?
  _qs_style_is fire || return
  local -A c=("${(@kv)_qs_fire_colors}")
  local branch=$(_qs_branch) glyph=$'' git_glyph=$''
  local last=${c[ember]} out=""

  out+="%F{${c[ember]}}▁▂▃"
  out+="%K{${c[ember]}}%F{${c[emberText]}} $glyph %1~ "
  if [[ -n $branch ]]; then
    out+="%K{${c[flame]}}%F{${c[flameText]}} $git_glyph $(_qs_esc $branch) "
    last=${c[flame]}
  fi
  if [[ -n $_qs_took ]]; then
    out+="%K{${c[spark]}}%F{${c[sparkText]}} $_qs_took "
    last=${c[spark]}
  fi
  out+="%k%F{$last}▃▂▁%f"$'\n'

  if (( exit_code )); then
    out+="%F{${c[fail]}}»%f "
  else
    out+="%F{${c[spark]}}»%f "
  fi

  PROMPT=$out
  RPROMPT=""
}

add-zsh-hook precmd _qs_fire_precmd
