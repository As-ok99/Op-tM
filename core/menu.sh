#!/usr/bin/env bash
# core/menu.sh - pure-bash TUI menu engine (ANSI escapes, no dialog/whiptail).
# Caller sets MENU_ITEMS[] / MENU_STATUS[] / MENU_TITLE / MENU_SUBTITLE, then:
#   menu_select  -> 0 selected (MENU_RESULT=index), 1 quit/ESC/q/EOF

menu_fit() { # menu_fit <string> <maxwidth> : truncate (ASCII-safe for our labels)
  local s="$1" w="$2"
  if [ "${#s}" -gt "$w" ] && [ "$w" -gt 0 ]; then s="${s:0:$w}"; fi
  printf '%s' "$s"
}

menu_draw() { # menu_draw <selected>
  local sel="$1" cols i label status lw
  cols="${COLUMNS:-80}"
  if command -v tput >/dev/null 2>&1; then
    local tc; tc="$(tput cols 2>/dev/null || echo 80)"
    case "$tc" in (*[!0-9]*|'') : ;; (*) cols="$tc" ;; esac
  fi
  [ "$cols" -lt 24 ] && cols=24
  printf '\033[H\033[2J'
  printf '  %s\n' "$(menu_fit "Op-tM - OpenCode Termux Modular" $((cols - 4)))"
  printf '  %s\n\n' "$UI_MUTED$(menu_fit "${MENU_SUBTITLE:-arrow keys or j/k - Enter select - q/Esc quit}" $((cols - 4)))$UI_RESET"
  for ((i = 0; i < ${#MENU_ITEMS[@]}; i++)); do
    label="${MENU_ITEMS[$i]}"; status="${MENU_STATUS[$i]:-}"
    lw=$((cols - ${#status} - 8))
    [ "$lw" -lt 8 ] && lw=8
    label="$(menu_fit "$label" "$lw")"
    # pad label to lw so status column aligns; never exceed terminal width
    local row
    row="$(printf '  %-*s  %s' "$lw" "$label" "$status")"
    row="$(menu_fit "$row" "$cols")"
    if [ "$i" = "$sel" ]; then
      printf '%s%s%s\n' "$UI_SEL_BG$UI_SEL_FG$UI_BOLD" "$row" "$UI_RESET"
    else
      printf '%s%s%s\n' "$UI_MUTED" "$row" "$UI_RESET"
    fi
  done
  printf '\n  %s\n' "$UI_MUTED$(menu_fit "^v / j k move - Enter select - q quit" $((cols - 4)))$UI_RESET"
}

menu_select() {
  local fd="${OPTM_INPUT_FD:-0}" sel=0 saved='' key='' seq=''
  MENU_RESULT=-1
  if ! [ -t "$fd" ] 2>/dev/null; then
    opt_warn "menu needs a TTY (stdin is not a terminal). Run op-tm in a terminal, or install with:"
    opt_warn "  curl -fsSL https://raw.githubusercontent.com/$OPTM_REPO_SLUG/main/install.sh | bash"
    return 1
  fi
  saved="$(stty -g <&"$fd" 2>/dev/null || true)"
  # shellcheck disable=SC2064
  trap "stty ${saved:-sane} <&$fd 2>/dev/null; printf '\033[?25h'; true" EXIT INT TERM
  stty -echo -icanon <&"$fd" 2>/dev/null || true
  printf '\033[?25l'
  # shellcheck disable=SC2064
  trap "stty ${saved:-sane} <&$fd 2>/dev/null; printf '\033[?25h'; trap - EXIT INT TERM; return 1" INT TERM
  while true; do
    menu_draw "$sel"
    IFS= read -rsn1 -d '' -t 30 key <&"$fd" || { MENU_RESULT=-1; break; }
    case "$key" in
      $'\x1b')
        seq=''
        IFS= read -rsn2 -d '' -t 0.05 seq <&"$fd" || seq="${seq:-}"
        case "$seq" in
          '[A') [ "$sel" -gt 0 ] && sel=$((sel - 1)) ;;
          '[B') [ "$sel" -lt $((${#MENU_ITEMS[@]} - 1)) ] && sel=$((sel + 1)) ;;
          '') MENU_RESULT=-1; break ;;
          *) : ;; # unknown escape: ignore
        esac
        ;;
      j) [ "$sel" -lt $((${#MENU_ITEMS[@]} - 1)) ] && sel=$((sel + 1)) ;;
      k) [ "$sel" -gt 0 ] && sel=$((sel - 1)) ;;
      q|Q) MENU_RESULT=-1; break ;;
      $'\x03') MENU_RESULT=-1; break ;; # Ctrl-C in raw mode
      $'\n'|$'\r') MENU_RESULT="$sel"; break ;;
      *) : ;;
    esac
  done
  stty "${saved:-sane}" <&"$fd" 2>/dev/null || true
  printf '\033[?25h'
  trap - EXIT INT TERM
  [ "$MENU_RESULT" -ge 0 ]
}
