#!/usr/bin/env bash
# core/menu.sh - pure-bash TUI menu engine (ANSI escapes, no dialog/whiptail).
# Caller sets MENU_ITEMS[] / MENU_STATUS[] / MENU_TITLE / MENU_SUBTITLE, then:
#   menu_select  -> 0 selected (MENU_RESULT=index), 1 quit/ESC/q/EOF
#
# Rendering: Vercel-CLI-style box drawn once in full, then patched in place
# (selection rows are rewritten where they stand - no clear-screen flicker
# on every keypress). The list is windowed to the terminal height, the size
# is re-polled while waiting for a key (resize-safe), and every line is
# fitted/padded by display width (Thai combining marks count as zero), so
# shrinking the terminal truncates labels instead of breaking the layout.
# Input hardening: pending bytes are drained on entry, Enter presses that
# arrive during a short sliding cooldown after entry are ignored, and
# held-key auto-repeat of a navigation key is coalesced. A held/double
# Enter can no longer bounce back from an action and immediately
# re-select whatever item happens to be highlighted.

_menu_now_ms() { # -> epoch milliseconds (result via stdout)
  local t="${EPOCHREALTIME:-0}" s f
  s="${t%%.*}"; f="${t#*.}"; f="${f:0:3}"
  case "$s" in (*[!0-9]*|'') s=0 ;; esac
  case "$f" in (*[!0-9]*|'') f=0 ;; esac
  printf '%s' $((10#$s * 1000 + 10#$f))
}

_menu_cw() { # <char> -> sets _MENU_CW (0 combining, 2 wide, else 1)
  local cp=63
  if [ "$1" = "'" ]; then cp=39; else printf -v cp '%d' "'$1" 2>/dev/null || cp=63; fi
  if (( cp == 0x0E31 || (cp >= 0x0E34 && cp <= 0x0E3A) || (cp >= 0x0E47 && cp <= 0x0E4E) || (cp >= 0x0300 && cp <= 0x036F) || cp == 0x200B )); then
    _MENU_CW=0
  elif (( (cp >= 0x1100 && cp <= 0x115F) || (cp >= 0x2E80 && cp <= 0x9FFF) || (cp >= 0xAC00 && cp <= 0xD7A3) || (cp >= 0xF900 && cp <= 0xFAFF) || (cp >= 0xFE30 && cp <= 0xFE6F) || (cp >= 0xFF00 && cp <= 0xFF60) || (cp >= 0x1F300 && cp <= 0x1FAFF) || (cp >= 0x20000 && cp <= 0x3FFFD) )); then
    _MENU_CW=2
  else
    _MENU_CW=1
  fi
}

_menu_strwidth() { # <string> -> sets _MENU_W (display columns)
  local s="$1" i w=0
  for ((i = 0; i < ${#s}; i++)); do
    _menu_cw "${s:i:1}"
    w=$((w + _MENU_CW))
  done
  _MENU_W=$w
}

_menu_fitw() { # <string> <maxwidth> -> sets _MENU_FIT, truncated with ellipsis
  local s="$1" max="$2" i w=0 out=''
  if [ "$max" -le 0 ]; then _MENU_FIT=''; return; fi
  _menu_strwidth "$s"
  if [ "$_MENU_W" -le "$max" ]; then _MENU_FIT="$s"; return; fi
  for ((i = 0; i < ${#s}; i++)); do
    _menu_cw "${s:i:1}"
    [ $((w + _MENU_CW)) -gt $((max - 1)) ] && break
    out+="${s:i:1}"; w=$((w + _MENU_CW))
  done
  _MENU_FIT="${out}…"
}

_menu_term_size() { # <fd> -> sets _MENU_COLS / _MENU_ROWS
  local fd="$1" sz='' r='' c=''
  _MENU_COLS="${COLUMNS:-80}"; _MENU_ROWS="${LINES:-24}"
  sz="$(stty size <&"$fd" 2>/dev/null || true)"
  r="${sz%% *}"; c="${sz##* }"
  case "$r" in (*[!0-9]*|'') : ;; (*) [ "$r" -gt 0 ] && _MENU_ROWS="$r" ;; esac
  case "$c" in (*[!0-9]*|'') : ;; (*) [ "$c" -gt 0 ] && _MENU_COLS="$c" ;; esac
  if [ -z "$sz" ] && command -v tput >/dev/null 2>&1; then
    local tc tl
    tc="$(tput cols 2>/dev/null || echo 80)"; tl="$(tput lines 2>/dev/null || echo 24)"
    case "$tc" in (*[!0-9]*|'') : ;; (*) _MENU_COLS="$tc" ;; esac
    case "$tl" in (*[!0-9]*|'') : ;; (*) _MENU_ROWS="$tl" ;; esac
  fi
  case "$_MENU_COLS" in (*[!0-9]*|'') _MENU_COLS=80 ;; esac
  case "$_MENU_ROWS" in (*[!0-9]*|'') _MENU_ROWS=24 ;; esac
  [ "$_MENU_COLS" -lt 24 ] && _MENU_COLS=24
  [ "$_MENU_ROWS" -lt 8 ] && _MENU_ROWS=8
}

_menu_build_lines() { # <sel> -> MENU_LINES[] (ansi-styled, exact box width)
  local sel="$1" bw=$((_MENU_COLS - 2)) cw=$((_MENU_COLS - 6)) # cw = bw-4 (borders + 2 spaces)
  local dashes seg sp pad i label status marker sw lw labelw sb plain
  local visible=$((_MENU_ROWS - 7)) n=${#MENU_ITEMS[@]}
  [ "$visible" -lt 1 ] && visible=1
  [ "$visible" -gt "$n" ] && visible="$n"
  [ -z "${_MENU_WIN_START:-}" ] && _MENU_WIN_START=0
  if [ "$sel" -lt "$_MENU_WIN_START" ]; then _MENU_WIN_START="$sel"; fi
  if [ "$sel" -ge $((_MENU_WIN_START + visible)) ]; then _MENU_WIN_START=$((sel - visible + 1)); fi
  local maxstart=$((n - visible)); [ "$maxstart" -lt 0 ] && maxstart=0
  [ "$_MENU_WIN_START" -gt "$maxstart" ] && _MENU_WIN_START="$maxstart"
  [ "$_MENU_WIN_START" -lt 0 ] && _MENU_WIN_START=0

  printf -v dashes '%*s' $((bw - 2)) ''; dashes="${dashes// /─}"
  MENU_LINES=()
  MENU_LINES+=("${UI_MUTED}┌${dashes}┐${UI_RESET}")

  seg="▲ ${MENU_TITLE:-Op-tM - OpenCode Termux Modular}"
  _menu_fitw "$seg" "$cw"; seg="$_MENU_FIT"
  _menu_strwidth "$seg"; pad=$((cw - _MENU_W)); [ "$pad" -lt 0 ] && pad=0
  printf -v sp '%*s' "$pad" ''
  MENU_LINES+=("${UI_MUTED}│${UI_RESET} $UI_ACCENT$seg$UI_RESET$sp ${UI_MUTED}│${UI_RESET}")

  seg="${MENU_SUBTITLE:-arrow keys or j/k - Enter select - q/Esc quit}"
  _menu_fitw "$seg" "$cw"; seg="$_MENU_FIT"
  _menu_strwidth "$seg"; pad=$((cw - _MENU_W)); [ "$pad" -lt 0 ] && pad=0
  printf -v sp '%*s' "$pad" ''
  MENU_LINES+=("${UI_MUTED}│ $seg$sp │${UI_RESET}")
  MENU_LINES+=("${UI_MUTED}├${dashes}┤${UI_RESET}")

  for ((i = _MENU_WIN_START; i < _MENU_WIN_START + visible && i < n; i++)); do
    label="${MENU_ITEMS[i]}"; status="${MENU_STATUS[i]:-}"
    marker='  '; [ "$i" = "$sel" ] && marker='› '
    _menu_strwidth "$status"; sw=$_MENU_W
    lw=$((cw - 3 - sw)); [ "$lw" -lt 4 ] && lw=4
    _menu_fitw "$label" "$lw"; label="$_MENU_FIT"
    _menu_strwidth "$label"; labelw=$_MENU_W
    sb=$((cw - 2 - labelw - 1)); [ "$sb" -lt 0 ] && sb=0
    _menu_fitw "$status" "$sb"; status="$_MENU_FIT"
    _menu_strwidth "$status"; sw=$_MENU_W
    pad=$((cw - 2 - labelw - sw)); [ "$pad" -lt 0 ] && pad=0
    printf -v sp '%*s' "$pad" ''
    plain="${marker}${label}${sp}${status}"
    if [ "$i" = "$sel" ]; then
      MENU_LINES+=("${UI_MUTED}│${UI_RESET} $UI_SEL_BG$UI_SEL_FG$UI_BOLD$plain$UI_RESET ${UI_MUTED}│${UI_RESET}")
    else
      MENU_LINES+=("${UI_MUTED}│${UI_RESET} ${marker}${label}${sp}${UI_MUTED}${status}${UI_RESET} ${UI_MUTED}│${UI_RESET}")
    fi
  done

  MENU_LINES+=("${UI_MUTED}├${dashes}┤${UI_RESET}")
  local hint="${MENU_HINT:-^v/jk move · Enter select · q/Esc quit}" counter='' hw
  if [ "$n" -gt "$visible" ]; then counter="$((_MENU_WIN_START + 1))-$((_MENU_WIN_START + visible))/$n"; fi
  _menu_strwidth "$counter"; hw=$((cw - _MENU_W)); [ -n "$counter" ] && hw=$((hw - 1))
  [ "$hw" -lt 0 ] && hw=0
  _menu_fitw "$hint" "$hw"; hint="$_MENU_FIT"
  _menu_strwidth "$hint$counter"; pad=$((cw - _MENU_W)); [ "$pad" -lt 0 ] && pad=0 # pad includes the hint/counter separator
  printf -v sp '%*s' "$pad" ''
  MENU_LINES+=("${UI_DIM}${UI_MUTED}│ $hint$sp$counter │${UI_RESET}")
  MENU_LINES+=("${UI_MUTED}└${dashes}┘${UI_RESET}")
}

_menu_render() { # <full|partial>
  local i
  if [ "$1" = full ] || [ "${_MENU_PREV_COUNT:-0}" != "${#MENU_LINES[@]}" ]; then
    printf '\033[H\033[2J'
  else
    printf '\033[%dA' $((_MENU_PREV_COUNT - 1))
  fi
  for ((i = 0; i < ${#MENU_LINES[@]}; i++)); do
    printf '\r%s\033[K' "${MENU_LINES[i]}"
    [ "$i" -lt $(( ${#MENU_LINES[@]} - 1 )) ] && printf '\n'
  done
  _MENU_PREV_COUNT=${#MENU_LINES[@]}
}

menu_draw() { # <selected> [full]
  local sel="$1" mode="${2:-partial}"
  _menu_term_size "${OPTM_INPUT_FD:-0}"
  _menu_build_lines "$sel"
  if [ "$mode" != full ] && [ "${_MENU_COLS}" = "${_MENU_PREV_COLS:-}" ] && [ "${_MENU_ROWS}" = "${_MENU_PREV_ROWS:-}" ] \
     && [ "$sel" = "${_MENU_PREV_SEL:-}" ] && [ "${#MENU_LINES[@]}" = "${_MENU_PREV_COUNT:-}" ] \
     && [ "${_MENU_WIN_START}" = "${_MENU_PREV_WIN:-}" ]; then
    return 0 # nothing changed (e.g. resize-poll tick): skip redraw entirely
  fi
  if [ "$mode" = full ] || [ "${_MENU_COLS}" != "${_MENU_PREV_COLS:-}" ] || [ "${_MENU_ROWS}" != "${_MENU_PREV_ROWS:-}" ]; then
    _menu_render full
  else
    _menu_render partial
  fi
  _MENU_PREV_COLS="$_MENU_COLS"; _MENU_PREV_ROWS="$_MENU_ROWS"
  _MENU_PREV_SEL="$sel"; _MENU_PREV_WIN="$_MENU_WIN_START"
}

_menu_drain() { # <fd>: discard pending input until 60ms quiet (max 500ms)
  local fd="$1" k='' start now
  start="$(_menu_now_ms)"
  while :; do
    IFS= read -rsn1 -d '' -t 0.06 k <&"$fd" || break
    now="$(_menu_now_ms)"
    [ $((now - start)) -ge 500 ] && break
  done
}

menu_select() {
  local fd="${OPTM_INPUT_FD:-0}" sel=0 saved='' key='' seq='' rc=0
  local last_nav='' last_nav_ms=0 enter_ignore_until=0 nav_id='' now=0 force_full=1
  MENU_RESULT=-1
  if ! [ -t "$fd" ] 2>/dev/null; then
    opt_warn "menu needs a TTY (stdin is not a terminal). Run op-tm in a terminal, or install with:"
    opt_warn "  curl -fsSL https://raw.githubusercontent.com/$OPTM_REPO_SLUG/main/install.sh | bash"
    return 1
  fi
  saved="$(stty -g <&"$fd" 2>/dev/null || true)"
  # shellcheck disable=SC2064
  trap "stty ${saved:-sane} <&$fd 2>/dev/null; printf '\033[?25h'; true" EXIT
  # shellcheck disable=SC2064
  trap "stty ${saved:-sane} <&$fd 2>/dev/null; printf '\033[?25h'; trap - EXIT INT TERM; return 1" INT TERM
  stty -echo -icanon <&"$fd" 2>/dev/null || true
  printf '\033[?25l'
  _menu_drain "$fd"
  now="$(_menu_now_ms)"; enter_ignore_until=$((now + 600))
  _MENU_WIN_START=0; _MENU_PREV_COLS=''; _MENU_PREV_ROWS=''; _MENU_PREV_SEL=''; _MENU_PREV_WIN=''; _MENU_PREV_COUNT=0
  while true; do
    if [ "$force_full" = 1 ]; then menu_draw "$sel" full; force_full=0; else menu_draw "$sel"; fi
    key=''; nav_id=''
    IFS= read -rsn1 -d '' -t 0.25 key <&"$fd"; rc=$?
    if [ "$rc" -ne 0 ]; then
      [ "$rc" -gt 128 ] && continue # poll tick: loop top re-checks terminal size
      MENU_RESULT=-1; break        # EOF / read error
    fi
    if [ "$key" = $'\x1b' ]; then
      seq=''
      IFS= read -rsn2 -d '' -t 0.05 seq <&"$fd" || seq="${seq:-}"
      case "$seq" in
        '[A') nav_id='U' ;;
        '[B') nav_id='D' ;;
        '') MENU_RESULT=-1; break ;;
        *) nav_id='' ;;
      esac
    elif [ "$key" = 'j' ]; then nav_id='D'
    elif [ "$key" = 'k' ]; then nav_id='U'
    elif [ "$key" = 'q' ] || [ "$key" = 'Q' ]; then MENU_RESULT=-1; break
    elif [ "$key" = $'\x03' ]; then MENU_RESULT=-1; break
    elif [ "$key" = $'\n' ] || [ "$key" = $'\r' ]; then
      now="$(_menu_now_ms)"
      if [ "$now" -lt "$enter_ignore_until" ]; then
        enter_ignore_until=$((now + 300)) # sliding: holding Enter never selects
        continue
      fi
      MENU_RESULT="$sel"; break
    else
      continue
    fi
    if [ -n "$nav_id" ]; then
      now="$(_menu_now_ms)"
      if [ "$nav_id" = "$last_nav" ] && [ $((now - last_nav_ms)) -lt 70 ]; then
        last_nav_ms="$now" # held-key auto-repeat: coalesce into the first step
        continue
      fi
      last_nav="$nav_id"; last_nav_ms="$now"
      if [ "$nav_id" = 'U' ]; then
        [ "$sel" -gt 0 ] && sel=$((sel - 1))
      else
        [ "$sel" -lt $((${#MENU_ITEMS[@]} - 1)) ] && sel=$((sel + 1))
      fi
    fi
  done
  stty "${saved:-sane}" <&"$fd" 2>/dev/null || true
  printf '\033[?25h'
  trap - EXIT INT TERM
  [ "$MENU_RESULT" -ge 0 ]
}
