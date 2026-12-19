#!/usr/bin/env bash
# modules/setup_skills.sh - skill-creator/SKILL.md from assets + directory skeleton only.
# Support files (agents/, scripts/, ...) are NOT fabricated; restore them from a backup if needed.

opt_setup_skills() {
  local dst
  backup_before_write
  dst="$(opt_oc_dir)/skills/skill-creator"
  mkdir -p "$dst/agents" "$dst/scripts" "$dst/references" "$dst/eval-viewer" "$dst/assets"
  cat "$OPTM_ROOT/assets/SKILL.md" | write_if_changed "$dst/SKILL.md"
  opt_log "skill-creator SKILL.md installed (support dirs created, files not fabricated)"
}
