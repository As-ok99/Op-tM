#!/usr/bin/env bash
# core/ui.sh - Vercel CLI style: monochrome palette (bright-white bold
# headings, gray secondary text, inverted selection row). Semantic
# green/red are kept only for PASS/FAIL status lines so results stay
# scannable. Colors only on a TTY and when NO_COLOR unset.

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  UI_RESET=$'\033[0m'; UI_BOLD=$'\033[1m'; UI_DIM=$'\033[2m'
  UI_ACCENT=$'\033[1;97m'; UI_MUTED=$'\033[90m'
  UI_GREEN=$'\033[38;5;42m'; UI_RED=$'\033[38;5;203m'; UI_YELLOW=$'\033[1m'
  UI_SEL_BG=$'\033[7m'; UI_SEL_FG=$'\033[1m'
else
  UI_RESET=''; UI_BOLD=''; UI_DIM=''; UI_ACCENT=''; UI_MUTED=''
  UI_GREEN=''; UI_RED=''; UI_YELLOW=''; UI_SEL_BG=''; UI_SEL_FG=''
fi

ui_title()    { printf '%s%s%s\n' "$UI_BOLD$UI_ACCENT" "$1" "$UI_RESET"; }
ui_muted()    { printf '%s%s%s\n' "$UI_MUTED" "$1" "$UI_RESET"; }
ui_ok()       { printf '%sPASS%s %s\n' "$UI_GREEN" "$UI_RESET" "$1"; }
ui_fail()     { printf '%sFAIL%s %s\n' "$UI_RED" "$UI_RESET" "$1"; }
ui_warnline() { printf '%sWARN%s %s\n' "$UI_YELLOW" "$UI_RESET" "$1"; }
ui_accent()   { printf '%s%s%s\n' "$UI_ACCENT" "$1" "$UI_RESET"; }

# Input fd for interactive reads: 0 normally, redirected fd when run via curl|bash.
opt_input_fd() { printf '%s' "${OPTM_INPUT_FD:-0}"; }

ui_read_line() { # ui_read_line <prompt> <varname>
  local prompt="$1" var="$2" fd val=''
  fd="$(opt_input_fd)"
  if [ -t "$fd" ] 2>/dev/null; then printf '%s' "$prompt"; fi
  IFS= read -r val <&"$fd" || val="${val:-}"
  printf -v "$var" '%s' "$val"
}

ui_read_secret() { # ui_read_secret <prompt> <varname>
  local prompt="$1" var="$2" fd val=''
  fd="$(opt_input_fd)"
  if [ -t "$fd" ] 2>/dev/null; then
    printf '%s' "$prompt"
    stty -echo <&"$fd" 2>/dev/null || true
    IFS= read -r val <&"$fd" || val="${val:-}"
    stty echo <&"$fd" 2>/dev/null || true
    printf '\n'
  else
    IFS= read -r val <&"$fd" || val="${val:-}"
  fi
  printf -v "$var" '%s' "$val"
}

ui_pause() { # ui_pause [message]
  local fd; fd="$(opt_input_fd)"
  [ -t "$fd" ] 2>/dev/null || return 0
  ui_muted "${1:-Press Enter to return to the menu}"
  IFS= read -r _opt_pause_line <&"$fd" || true
}

# ui_spinner_run <label> <cmd...> : run a long command with a spinner instead
# of silence. Output is captured; shown (tail) only on failure.
ui_spinner_run() {
  local label="$1"; shift
  local logf rc pid frames='|/-\' i=0 frame
  if ! [ -t 1 ]; then "$@" ; return $?; fi
  logf="$(mktemp)"
  "$@" >"$logf" 2>&1 &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    frame="${frames:$((i % 4)):1}"; i=$((i + 1))
    printf '\r%s %s ... %s%s' "$frame" "$label" "$UI_MUTED" "$UI_RESET"
    sleep 0.1
  done
  wait "$pid"; rc=$?
  printf '\r\033[K'
  if [ "$rc" -ne 0 ]; then
    printf '%sfailed%s: %s (exit %s)\n' "$UI_RED" "$UI_RESET" "$label" "$rc"
    tail -n 30 "$logf" >&2 || true
    rm -f "$logf"; return "$rc"
  fi
  printf '%s:%s %s\n' "$UI_GREEN" "$UI_RESET" "$label"
  rm -f "$logf"; return 0
}
