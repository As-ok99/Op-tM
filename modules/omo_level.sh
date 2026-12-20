#!/usr/bin/env bash
# modules/omo_level.sh - EXPERIMENTAL capability dashboard ("omo level").
# Grades this machine in contiguous OMO tiers and offers one-click
# "level up" actions that delegate to flows that already exist:
#   L0 core     opencode pinned installed
#   L1 plugin   oh-my-openagent pinned in config
#   L2 tools    node + ripgrep + jq on PATH (agent search/JSON basics)
#   L3 runtime  bundled sg actually executes on this system
# The dashboard itself is read-only. Developed and tried only on the
# author's Android 10 device; other devices/versions are best-effort
# (see the README section "op-tm-omo-level").

_omo_level_tier() { # -> sets _OMO_L0.._OMO_L3 (0/1) and _OMO_TIER (-1 none, 0..3)
  _state_prime_opencode_cache
  _OMO_L0=0; _OMO_L1=0; _OMO_L2=0; _OMO_L3=0; _OMO_TIER=-1
  [ "$(state_opencode)" = "installed" ] && _OMO_L0=1
  [ "$(state_plugin)" = "pinned" ] && _OMO_L1=1
  if command -v node >/dev/null 2>&1 && command -v rg >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then _OMO_L2=1; fi
  [ "$(state_astgrep)" = "present" ] && _OMO_L3=1
  [ "$_OMO_L0" = 1 ] && _OMO_TIER=0
  if [ "$_OMO_L0" = 1 ] && [ "$_OMO_L1" = 1 ]; then _OMO_TIER=1; fi
  if [ "$_OMO_L0" = 1 ] && [ "$_OMO_L1" = 1 ] && [ "$_OMO_L2" = 1 ]; then _OMO_TIER=2; fi
  if [ "$_OMO_L0" = 1 ] && [ "$_OMO_L1" = 1 ] && [ "$_OMO_L2" = 1 ] && [ "$_OMO_L3" = 1 ]; then _OMO_TIER=3; fi
}

state_omo_level() { # menu status: none | L0 | L1 | L2 | L3 (cheap probes only)
  _omo_level_tier
  if [ "$_OMO_TIER" -lt 0 ]; then printf 'none'; else printf 'L%s' "$_OMO_TIER"; fi
}

_omo_yn() { if command -v "$1" >/dev/null 2>&1; then printf 'yes'; else printf 'no'; fi; }

_omo_mark() { # 1 -> green check, else muted cross
  if [ "$1" = "1" ]; then printf '%s✓%s' "$UI_GREEN" "$UI_RESET"; else printf '%s✗%s' "$UI_MUTED" "$UI_RESET"; fi
}

_omo_tools_state() { # menu status for the pkg-tools action
  if command -v node >/dev/null 2>&1 && command -v rg >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
    printf 'ready'
  elif command -v node >/dev/null 2>&1 || command -v rg >/dev/null 2>&1 || command -v jq >/dev/null 2>&1; then
    printf 'partial'
  else
    printf 'not set'
  fi
}

opt_omo_level_show() { # read-only dashboard
  _omo_level_tier
  local env_type rel='-' sdk='-' arch cores ram='-' disk chrome omocli next=''
  env_type="$(opt_env_type)"
  if command -v getprop >/dev/null 2>&1; then
    rel="$(getprop ro.build.version.release 2>/dev/null || true)"; [ -n "$rel" ] || rel='-'
    sdk="$(getprop ro.build.version.sdk 2>/dev/null || true)"; [ -n "$sdk" ] || sdk='-'
  fi
  arch="$(uname -m 2>/dev/null || echo '-')"
  cores="$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || echo '-')"
  if [ -r /proc/meminfo ]; then
    ram="$(awk '/MemAvailable/{printf "%.1fGB", $2/1048576}' /proc/meminfo 2>/dev/null)"; [ -n "$ram" ] || ram='-'
  fi
  disk="$(df -h "$HOME" 2>/dev/null | awk 'NR==2{print $4" free"}')"
  chrome="no"; curl -fsS --max-time 2 http://127.0.0.1:9222/json/version >/dev/null 2>&1 && chrome="yes"
  omocli="no"; [ -d "$HOME/.local/share/omo-cli" ] && omocli="yes"

  ui_title "op-tm-omo-level (experimental)"
  if [ "$_OMO_TIER" -lt 0 ]; then
    printf '  %-18s %s\n' "level" "none - core missing"
  else
    printf '  %-18s %s%s%s\n' "level" "$UI_ACCENT" "L$_OMO_TIER" "$UI_RESET"
  fi
  printf '  %-18s %s\n' "device" "house=$env_type · android $rel (API $sdk) · $arch · ${cores} cores · RAM ~$ram · disk $disk"
  printf '  %s L0 core    - opencode pinned (%s)\n' "$(_omo_mark "$_OMO_L0")" "$(state_opencode)"
  printf '  %s L1 plugin  - oh-my-openagent pinned (%s)\n' "$(_omo_mark "$_OMO_L1")" "$(state_plugin)"
  printf '  %s L2 tools   - node + ripgrep + jq (%s)\n' "$(_omo_mark "$_OMO_L2")" "$(_omo_tools_state)"
  printf '  %s L3 runtime - sg executes here (%s)\n' "$(_omo_mark "$_OMO_L3")" "$(state_astgrep)"
  printf '  %-18s %s\n' "extras tools" "bun=$(_omo_yn bun) · shellcheck=$(_omo_yn shellcheck) · tmux=$(_omo_yn tmux) · gh=$(_omo_yn gh)"
  printf '  %-18s %s\n' "extras connected" "chrome9222=$chrome · omo-cli=$omocli · mcp=$(state_mcp) · models=$(state_models) · .env=$(state_env)"

  if [ "$_OMO_L0" != 1 ]; then next="next unlock (L0): run setup full - or setup oc / setup oc termux re for this house"
  elif [ "$_OMO_L1" != 1 ]; then next="next unlock (L1): menu -> setup plugin omo"
  elif [ "$_OMO_L2" != 1 ]; then next="next unlock (L2): here -> level up: pkg tools (or setup full)"
  elif [ "$_OMO_L3" != 1 ]; then next="next unlock (L3): here -> level up: fix ast-grep (needs the Termux ast-grep pkg; the Termux re repo has none yet)"
  else next="all tiers clear - extras above are optional"; fi
  printf '  %s%s%s\n' "$UI_ACCENT" "$next" "$UI_RESET"
  ui_muted "  experimental: tried only on the author's Android $rel device - other devices are best-effort, use on your own machine at your own discretion."
  ui_muted "  dashboard is read-only; level-up buttons only run existing setup/fix/continue flows."
}

opt_omo_level() {
  if [ "${1:-}" = "show" ]; then opt_omo_level_show; return 0; fi
  local env_type; env_type="$(opt_env_type)"
  MENU_TITLE="op-tm-omo-level"
  MENU_SUBTITLE="experimental · $env_type house"
  MENU_HINT="^v/jk move · Enter select · q/Esc back"
  MENU_ITEMS=("show my level" "level up: pkg tools" "level up: fix ast-grep" "continue session" "back")
  MENU_STATUS=("$(state_omo_level)" "$(_omo_tools_state)" "$(state_astgrep)" "" "")
  menu_select || return 0
  case "$MENU_RESULT" in
    0) opt_omo_level_show ;;
    1) OPTM_SKIP_OPENCODE=1 opt_setup_oc ;;
    2) opt_fix_astgrep ;;
    3) opt_continue ;;
    *) : ;;
  esac
}
