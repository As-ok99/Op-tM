#!/usr/bin/env bash
# modules/status.sh - dashboard from real machine state.

opt_status() {
  ui_title "Op-tM - status"
  printf '  %-18s %s\n' "opencode"      "$(state_opencode_version 2>/dev/null || echo '-')"
  printf '  %-18s %s\n' "opencode pin"  "$OPTM_PINNED_OPENCODE_VERSION"
  printf '  %-18s %s\n' "plugin omo"    "$(state_plugin) ($OPTM_PINNED_PLUGIN)"
  printf '  %-18s %s\n' "models free"   "$(state_models) (expect 20/20)"
  printf '  %-18s %s\n' "mcp servers"   "$(state_mcp)"
  printf '  %-18s %s\n' ".env"          "$(state_env)"
  printf '  %-18s %s\n' "skill-creator" "$(state_skills)"
  printf '  %-18s %s\n' "backups"       "$(state_backup_count) (latest: $(state_backup_latest))"
  printf '  %-18s %s\n' "tools"         "node $(node --version 2>/dev/null || echo -) / bun $(bun --version 2>/dev/null || echo -) / python $(python3 --version 2>&1 | awk '{print $2}')"
  printf '  %-18s %s\n' "disk"          "$(df -h "$HOME" 2>/dev/null | awk 'NR==2{print $4" free"}')"
  printf '  %-18s %s\n' "environment"   "$(if opt_is_termux_re; then printf 'Termux re (%s)' "$PREFIX"; else printf 'Termux/other (%s)' "${PREFIX:-unset}"; fi)"
  printf '  %-18s %s\n' "repo"          "$OPTM_ROOT"
  ui_muted "  full check: choose validate or doctor in the menu"
}
