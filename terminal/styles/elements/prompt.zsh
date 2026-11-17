# prompt.zsh - the Elements terminal style
# ------------------------------------------------------------
# The four elements as rounded segments:
#   air   you            (pale gold)
#   water the folder     (blue, it flows with you)
#   earth the git branch (green, the stable part)
#   fire  how long the last command took (only from 2 s)
#   ❯ in the color of the last element shown, red when the command failed
#
# Fixed colors (like Pride, not the theme). Active only when the terminal
# style is "elements" (Control Menu › Style › Terminal).
#
# CHANGE IT: colors and glyphs in _qs_elements; the order of the parts in
# _qs_elements_precmd.

typeset -gA _qs_elements=(
  air       '#F5E6B8'
  airText   '#633806'
  airGlyph  $'\U000f059d'
  water     '#185FA5'
  waterText '#E6F1FB'
  waterGlyph $'\U000f058c'
  earth     '#3B6D11'
  earthText '#EAF3DE'
  earthGlyph $'\U000f032a'
  fire      '#D85A30'
  fireText  '#FAECE7'
  fireGlyph $'\U000f0238'
  fail      '#E24B4A'
)

_qs_elements_precmd() {
  local exit_code=$?
  _qs_style_is elements || return
  local -A e=("${(@kv)_qs_elements}")
  local branch=$(_qs_branch)
  local -a parts=(
    air   "%n"
    water "%~"
  )
  [[ -n $branch ]] && parts+=(earth "$(_qs_esc $branch)")
  [[ -n $_qs_took ]] && parts+=(fire "$_qs_took")

  local out="" element text i first=1
  for (( i = 1; i <= ${#parts}; i += 2 )); do
    element=${parts[i]}
    text=${parts[i+1]}
    # Round cap before the first part.
    if (( first )); then
      out+="%F{${e[$element]}}"$''
      first=0
    fi
    out+="%K{${e[$element]}}%F{${e[${element}Text]}} ${e[${element}Glyph]} $text "
  done
  out+="%k%F{${e[$element]}}"$''"%f "

  if (( exit_code )); then
    out+="%F{${e[fail]}}❯%f "
  else
    out+="%F{${e[$element]}}❯%f "
  fi

  PROMPT=$out
  RPROMPT=""
}

add-zsh-hook precmd _qs_elements_precmd
