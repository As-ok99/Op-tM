#!/usr/bin/env bash
# modules/setup_full.sh - full setup: OC + plugin/omo + skills + MCP + env, one backup.

opt_setup_full() {
  OPTM_BACKUP_DONE=""
  backup_before_write
  opt_setup_oc || return 1
  opt_setup_plugin_omo || return 1
  opt_setup_skills || return 1
  opt_setup_mcp || return 1
  opt_setup_env || return 1
  opt_log "full setup written - validating"
  opt_validate
}
