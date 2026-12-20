#!/usr/bin/env bash
# modules/fix_astgrep.sh - repair OMO's bundled ast-grep runtime on Android.
# The plugin downloads a glibc linux-arm64 `sg` binary, which cannot exec
# on Android (no glibc loader: "required file not found"). When a
# Termux-built ast-grep (pkg) is present, point the runtime path at it
# (keeping the bundled binary as sg.glibc.bak) so OMO's sg tool works.
# Termux re's pkg repo has no ast-grep package yet: this reports that
# plainly and downloads nothing - no unverified binaries are fetched.

_astgrep_runtime() { printf '%s' "$(opt_omo_dir)/runtime/ast-grep/linux-arm64/sg"; }

state_astgrep() { # present | broken | not set
  local sg; sg="$(_astgrep_runtime)"
  if [ -x "$sg" ] && "$sg" --version >/dev/null 2>&1; then printf 'present'
  elif [ -e "$sg" ]; then printf 'broken'
  else printf 'not set'; fi
}

opt_fix_astgrep() {
  local sg sys has_pkg=0
  sg="$(_astgrep_runtime)"
  if [ -x "$sg" ] && "$sg" --version >/dev/null 2>&1; then
    opt_log "ast-grep runtime OK: $sg ($("$sg" --version 2>/dev/null | head -n 1))"
    return 0
  fi
  sys="$(command -v ast-grep 2>/dev/null || true)"
  if [ -z "$sys" ] && command -v pkg >/dev/null 2>&1; then
    ui_spinner_run "pkg update" pkg update -y || true
    sys="$(command -v ast-grep 2>/dev/null || true)"
    if [ -z "$sys" ] && declare -F _pkg_available >/dev/null 2>&1 && _pkg_available ast-grep; then
      has_pkg=1
      ui_spinner_run "pkg install ast-grep" pkg install -y ast-grep || opt_warn "pkg install ast-grep failed"
      sys="$(command -v ast-grep 2>/dev/null || true)"
    fi
  fi
  if [ -z "$sys" ]; then
    if [ "$has_pkg" = 1 ]; then
      opt_warn "ast-grep is in the repo but the binary is still missing - try: pkg install ast-grep"
    elif opt_is_termux_re; then
      opt_warn "no ast-grep package in the Termux re repo yet - OMO sg tool unavailable on Termux re for now (official Termux has the pkg and this item fixes it there)"
    else
      opt_warn "ast-grep not installed and not available via pkg here - sg tool unavailable; nothing was downloaded"
    fi
    return 0
  fi
  mkdir -p "$(dirname "$sg")"
  if [ -e "$sg" ] && [ ! -L "$sg" ]; then
    cp "$sg" "$sg.glibc.bak" || { opt_err "backup of bundled sg failed - abort"; return 1; }
    opt_log "kept bundled sg at $sg.glibc.bak"
  fi
  rm -f "$sg"
  ln -s "$sys" "$sg" || { opt_err "link $sg -> $sys failed"; return 1; }
  if "$sg" --version >/dev/null 2>&1; then
    opt_log "ast-grep runtime fixed: $sg -> $sys ($("$sg" --version 2>/dev/null | head -n 1))"
    return 0
  fi
  opt_err "linked sg still cannot exec - rolling back"
  rm -f "$sg"
  [ -f "$sg.glibc.bak" ] && mv "$sg.glibc.bak" "$sg"
  return 1
}
