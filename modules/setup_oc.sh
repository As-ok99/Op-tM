#!/usr/bin/env bash
# modules/setup_oc.sh - OpenCode only (bionic pin, NOT npm). Honors
# --skip-pkg/--skip-opencode passed to op-tm/install.sh or env equivalents.

opt_setup_oc() {
  local cur cmd
  check_disk
  ensure_dirs
  if [ "${OPTM_SKIP_PKG:-0}" = "1" ]; then
    opt_log "skip pkg (--skip-pkg)"
  elif command -v pkg >/dev/null 2>&1; then
    ui_spinner_run "pkg update" pkg update -y || return 1
    ui_spinner_run "pkg install base packages" pkg install -y git curl ca-certificates nodejs python tmux bun gh coreutils || return 1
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
    return $?
  fi
  opt_log "installing opencode $OPTM_PINNED_OPENCODE_VERSION (current: ${cur:-none})"
  cmd="curl --retry 3 -fsSL $OPTM_OPENCODE_INSTALL_URL | OPENCODE_VERSION=$OPTM_PINNED_OPENCODE_VERSION bash"
  ui_spinner_run "install opencode (curl --retry 3)" bash -c "$cmd" || return 1
  hash -r 2>/dev/null || true
  cur="$(state_opencode_version)"
  if [ "$cur" != "$OPTM_PINNED_OPENCODE_VERSION" ]; then
    opt_warn "version after install: ${cur:-unknown} (expected $OPTM_PINNED_OPENCODE_VERSION)"
    return 1
  fi
  opt_log "opencode $cur verified"
}
