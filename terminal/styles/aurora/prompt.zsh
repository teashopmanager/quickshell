# prompt.zsh - the Aurora terminal style
# ------------------------------------------------------------
# The folder path fades letter by letter from green to violet, like the
# northern lights, with the git branch in pink after it:
#   ~/.config/quickshell  main
#   ✦
# The ✦ turns red when the last command failed.
#
# Fixed colors (like Pride, not the theme). Active only when the terminal
# style is "aurora" (Control Menu › Style › Terminal).
#
# CHANGE IT: the color stops in _qs_aurora_stops (two or more, in order),
# the branch and star colors below them.

zmodload zsh/mathfunc 2>/dev/null

typeset -ga _qs_aurora_stops=('#5DCAA5' '#1D9E75' '#378ADD' '#7F77DD' '#AFA9EC')
typeset -g _qs_aurora_branch='#ED93B1'
typeset -g _qs_aurora_star='#5DCAA5'
typeset -g _qs_aurora_fail='#E24B4A'

# Color at position 0..1 along the stops, as #rrggbb.
_qs_aurora_at() {
  local position=$1 count=${#_qs_aurora_stops}
  local scaled=$(( position * (count - 1) ))
  local index=$(( int(scaled) ))
  (( index >= count - 1 )) && index=$(( count - 2 ))
  local part=$(( scaled - index ))
  local from=${_qs_aurora_stops[index + 1]#\#} to=${_qs_aurora_stops[index + 2]#\#}
  local channel out="#"
  for channel in 1 3 5; do
    local a=$(( 16#${from[channel,channel+1]} )) b=$(( 16#${to[channel,channel+1]} ))
    out+=${(l:2::0:)$(( [##16] int(a + (b - a) * part) ))}
  done
  print -r -- ${(L)out}
}

_qs_aurora_precmd() {
  local exit_code=$?
  _qs_style_is aurora || return
  local dir=${(%):-%~} out="" i char length
  length=${#dir}

  for (( i = 1; i <= length; i++ )); do
    char=${dir[i]}
    [[ $char == '%' ]] && char='%%'
    if (( length > 1 )); then
      out+="%F{$(_qs_aurora_at $(( (i - 1.0) / (length - 1) )))}$char"
    else
      out+="%F{${_qs_aurora_stops[1]}}$char"
    fi
  done

  local branch=$(_qs_branch) git_glyph=$''
  [[ -n $branch ]] && out+=" %F{$_qs_aurora_branch}$git_glyph $(_qs_esc $branch)"
  out+="%f"$'\n'

  if (( exit_code )); then
    out+="%F{$_qs_aurora_fail}✦%f "
  else
    out+="%F{$_qs_aurora_star}✦%f "
  fi

  PROMPT=$out
  RPROMPT=""
}

add-zsh-hook precmd _qs_aurora_precmd
