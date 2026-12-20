#!/usr/bin/env bash
# modules/opencode_cli.sh - thin guarded passthroughs to the opencode CLI.
# Additive only: existing setup flows are untouched. `continue` execs
# (replaces this process, like launching opencode directly); the listing
# passthroughs (sessions/models/stats) just print and return to the menu.

_oc_require() {
  if ! command -v opencode >/dev/null 2>&1; then
    opt_err "opencode not found - run setup first (menu: setup full)"
    return 1
  fi
}

opt_continue() { # opencode --continue [args...] (exec: replaces op-tm)
  _oc_require || return 1
  opt_log "continuing last opencode session"
  exec opencode --continue "$@"
}

opt_sessions() { # opencode session list [args...]
  _oc_require || return 1
  opencode session list "$@"
}

opt_models() { # opencode models [provider]
  _oc_require || return 1
  opencode models "$@"
}

opt_stats() { # opencode stats [args...]
  _oc_require || return 1
  opencode stats "$@"
}
