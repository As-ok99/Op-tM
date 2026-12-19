#!/usr/bin/env bash
# modules/update.sh - pull the latest Op-tM, then validate automatically.

state_update_status() {
  if [ -d "$OPTM_ROOT/.git" ]; then
    git -C "$OPTM_ROOT" rev-parse --short HEAD 2>/dev/null || printf 'git?'
  else
    printf 'not a repo'
  fi
}

opt_update() {
  local before after
  before="$(state_update_status)"
  if [ -d "$OPTM_ROOT/.git" ] && command -v git >/dev/null 2>&1; then
    opt_log "updating Op-tM in $OPTM_ROOT (was $before)"
    ui_spinner_run "git pull --ff-only" git -C "$OPTM_ROOT" pull --ff-only || return 1
  elif [ -f "$OPTM_ROOT/install.sh" ]; then
    opt_warn "not a git checkout - reinstalling from $OPTM_ROOT/install.sh"
    OPTM_NO_MENU=1 bash "$OPTM_ROOT/install.sh" --skip-pkg --skip-opencode >/dev/null || { opt_err "reinstall failed"; return 1; }
  else
    opt_err "cannot update: no .git and no install.sh in $OPTM_ROOT"; return 1
  fi
  after="$(state_update_status)"
  if [ "$before" = "$after" ]; then opt_log "already up to date ($after)"
  else opt_log "updated: $before -> $after (restart op-tm to run the new code)"; fi
  opt_log "validating after update"
  opt_validate
}
