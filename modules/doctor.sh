#!/usr/bin/env bash
# modules/doctor.sh - diagnose common failure modes. Read-only, returns 1 if any FAIL.

opt_doctor() {
  local fail=0 kb
  _state_prime_opencode_cache
  ui_title "Op-tM - doctor"
  # disk / curl(23)
  kb="$(df -k "$HOME" 2>/dev/null | awk 'NR==2{print $4}')"
  if [ -n "${kb:-}" ] && [ "$kb" -lt 2097152 ] 2>/dev/null; then
    ui_fail "disk free ${kb}KiB (< ~2GiB) - curl (23) write errors likely; free space first"; fail=1
  else ui_ok "disk free ${kb}KiB"; fi
  for c in git curl python3; do
    if command -v "$c" >/dev/null 2>&1; then ui_ok "$c present ($(command -v "$c"))"; else ui_fail "$c missing - pkg install -y $c"; fail=1; fi
  done
  for c in node npx bun; do
    if command -v "$c" >/dev/null 2>&1; then ui_ok "$c present"; else ui_warnline "$c missing - plugin/MCP first run needs it"; fi
  done
  # opencode pin
  if [ "$(state_opencode)" = "installed" ]; then ui_ok "opencode pinned $(state_opencode_version)"
  else ui_warnline "opencode state: $(state_opencode)"; fi
  local env_type; env_type="$(opt_env_type)"
  case "$env_type" in
    termux-re) ui_ok "Termux re detected (com.termux.re) - install opencode via 'setup oc termux re' (extract+copy)" ;;
    termux) ui_ok "Termux official detected - install opencode via 'setup oc' (bionic dpkg); 'setup oc termux re' not needed here" ;;
    *) ui_warnline "environment type '$env_type' (PREFIX=${PREFIX:-unset}) - standard 'setup oc' path applies; Termux re installer disabled" ;;
  esac
  # Chrome :9222
  if curl -fsS --max-time 2 http://127.0.0.1:9222/json/version >/dev/null 2>&1; then
    ui_ok "Chrome DevTools reachable at 127.0.0.1:9222"
  else
    ui_warnline "Chrome NOT reachable at 127.0.0.1:9222 - chrome-devtools MCP will fail; start Chrome with remote debugging"
  fi
  # Context7 env
  case "$(state_env)" in
    placeholder) ui_warnline ".env is placeholder - context7 MCP will return empty/401 until a real key is set" ;;
    set) ui_ok ".env key set (mode 600)" ;;
    *) ui_warnline ".env state: $(state_env)" ;;
  esac
  # omo-cli Android patch (CLI doctor workaround, not OpenCode itself)
  local pj="$HOME/.local/share/omo-cli/node_modules/oh-my-opencode/bin/platform.js"
  if [ -f "$pj" ] && grep -q 'android.*linux\|"linux"' "$pj" 2>/dev/null; then
    ui_ok "omo-cli Android platform patch present"
  elif [ -d "$HOME/.local/share/omo-cli" ]; then
    ui_warnline "omo-cli exists but Android patch not detected - 'oh-my-openagent doctor' may fail on Termux (OpenCode itself unaffected)"
  else
    ui_warnline "omo-cli not installed (~/.local/share/omo-cli missing) - only needed for the oh-my-openagent CLI, not the plugin"
  fi
  # ast-grep runtime: bundled file is named `sg` under linux-arm64/
  # (older builds called it `ast-grep`). A downloaded-but-not-runnable
  # binary (e.g. glibc build on Android) passes -x, so probe by running
  # it instead of only testing the execute bit.
  local sg_bin=""
  for sg_bin in "$(opt_omo_dir)/runtime/ast-grep/linux-arm64/sg" "$(opt_omo_dir)/runtime/ast-grep/linux-arm64/ast-grep"; do
    [ -x "$sg_bin" ] && break
    sg_bin=""
  done
  if [ -n "$sg_bin" ] && "$sg_bin" --version >/dev/null 2>&1; then ui_ok "ast-grep runtime present ($sg_bin)"
  elif [ -n "$sg_bin" ]; then ui_warnline "ast-grep runtime downloaded but not executable on this system ($sg_bin) - sg tool may be unavailable; try menu 'fix ast-grep' (needs Termux ast-grep pkg - not in Termux re repo yet)"
  else ui_warnline "ast-grep runtime missing at ~/.omo/runtime/ast-grep/linux-arm64/ (sg tool may be unavailable)"; fi
  [ "$fail" = "0" ] && opt_log "doctor: OK (warnings above, if any)" || opt_warn "doctor: FAILURES above"
  return "$fail"
}
