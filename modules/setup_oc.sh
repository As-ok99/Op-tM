#!/usr/bin/env bash
# modules/setup_oc.sh - OpenCode only (bionic pin, NOT npm). Honors
# --skip-pkg/--skip-opencode passed to op-tm/install.sh or env equivalents.
# Pkg step is repo-aware: Termux re (com.termux.re) ships no `nodejs` or
# `bun` package (it has `nodejs-lts` instead), and one unavailable name
# aborts the whole bulk `pkg install` transaction - which used to kill
# setup-full before any config was written. So: fall back to nodejs-lts
# when nodejs has no candidate, filter out any name without a candidate,
# warn (not abort) on optional failures, and only fail hard when an
# essential tool (git/curl/python3) is still missing afterwards.

_pkg_candidate() { # _pkg_candidate <pkg>: apt candidate version, empty if none
  apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/{print $2; exit}'
}

_pkg_available() { # _pkg_available <pkg>
  local c; c="$(_pkg_candidate "$1")"
  [ -n "$c" ] && [ "$c" != "(none)" ]
}

_setup_oc_pkg_list() { # -> sets _SETUP_OC_PKGS (available list) and _SETUP_OC_NODE_PKG
  # Core tools the agent runtime relies on: ripgrep backs grep/glob
  # search, jq backs JSON handling; both exist in official Termux and in
  # the Termux re repo, and are filtered like everything else below.
  local want="git curl ca-certificates python tmux gh coreutils ripgrep jq" avail="" node_pkg="" p
  if _pkg_available nodejs; then
    node_pkg="nodejs"
  elif _pkg_available nodejs-lts; then
    node_pkg="nodejs-lts"
    opt_log "nodejs has no candidate in this repo - using nodejs-lts instead"
  fi
  if [ -n "$node_pkg" ]; then
    want="$want $node_pkg npm"
  else
    opt_warn "no node runtime package (nodejs/nodejs-lts) in this repo - skipping npm too (npx MCP unavailable)"
  fi
  if _pkg_available bun; then
    want="$want bun"
  else
    opt_warn "bun not available via pkg in this repo (e.g. Termux re) - skipping bun; plugin itself is unaffected"
  fi
  # Optional extras only when the repo carries them, skipped silently when
  # not (ast-grep/shellcheck are absent from the Termux re repo today;
  # doctor and the fix-ast-grep item explain that path instead of warning
  # on every setup run).
  for p in ast-grep shellcheck; do
    _pkg_available "$p" && want="$want $p"
  done
  for p in $want; do
    if _pkg_available "$p"; then avail="$avail $p"; else opt_warn "pkg $p has no candidate in this repo - skipping"; fi
  done
  _SETUP_OC_NODE_PKG="$node_pkg"
  _SETUP_OC_PKGS="$avail"
}

opt_setup_oc() {
  local cur cmd p c
  _state_prime_opencode_cache
  check_disk
  ensure_dirs
  if [ "${OPTM_SKIP_PKG:-0}" = "1" ]; then
    opt_log "skip pkg (--skip-pkg)"
  elif command -v pkg >/dev/null 2>&1; then
    ui_spinner_run "pkg update" pkg update -y || return 1
    _setup_oc_pkg_list
    local avail="$_SETUP_OC_PKGS"
    # shellcheck disable=SC2086
    if ! ui_spinner_run "pkg install base packages" pkg install -y $avail; then
      opt_warn "bulk pkg install failed - retrying per-package"
      for p in $avail; do
        pkg install -y "$p" >/dev/null 2>&1 || opt_warn "pkg install failed: $p (continuing)"
      done
    fi
    for c in git curl python3; do
      if ! command -v "$c" >/dev/null 2>&1; then opt_err "required tool still missing after pkg step: $c"; return 1; fi
    done
  else
    opt_warn "pkg not found (not Termux?) - skipping pkg step"
  fi
  if [ "${OPTM_SKIP_OPENCODE:-0}" = "1" ]; then
    opt_log "skip opencode install (--skip-opencode)"; return 0
  fi
  cur="$(state_opencode_version)"
  if [ "$cur" = "$OPTM_PINNED_OPENCODE_VERSION" ]; then
    opt_log "opencode $OPTM_PINNED_OPENCODE_VERSION already installed - skipping installer"
    return 0
  fi
  if opt_is_termux_re; then
    # Termux re: bionic install.sh ends in `dpkg -i` of a com.termux payload,
    # which cannot land in this prefix - use the extract+copy module instead.
    opt_log "Termux re detected - delegating to setup-oc-termux-re (extract+copy)"
    opt_setup_oc_termux_re "$OPTM_PINNED_OPENCODE_VERSION"
    local _rc=$?
    _state_reset_opencode_cache # binary was replaced; next read must re-probe
    return "$_rc"
  fi
  opt_log "installing opencode $OPTM_PINNED_OPENCODE_VERSION (current: ${cur:-none})"
  cmd="curl --retry 3 -fsSL $OPTM_OPENCODE_INSTALL_URL | OPENCODE_VERSION=$OPTM_PINNED_OPENCODE_VERSION bash"
  ui_spinner_run "install opencode (curl --retry 3)" bash -c "$cmd" || return 1
  hash -r 2>/dev/null || true
  _state_reset_opencode_cache # installer just replaced the binary; re-probe below
  cur="$(state_opencode_version)"
  if [ "$cur" != "$OPTM_PINNED_OPENCODE_VERSION" ]; then
    opt_warn "version after install: ${cur:-unknown} (expected $OPTM_PINNED_OPENCODE_VERSION)"
    return 1
  fi
  opt_log "opencode $cur verified"
}
