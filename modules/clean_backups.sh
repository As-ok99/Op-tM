#!/usr/bin/env bash
# modules/clean_backups.sh - pick a backup, confirm, delete. Repeat until quit.

opt_clean_backups() {
  local dirs=() items=() d ans=''
  while true; do
    dirs=(); items=()
    while IFS= read -r d; do [ -n "$d" ] && dirs+=("$d") && items+=("$(basename "$d")"); done < <(list_backups)
    if [ "${#dirs[@]}" -eq 0 ]; then opt_log "no backups in $(opt_backup_root)"; return 0; fi
    MENU_ITEMS=("${items[@]}"); MENU_STATUS=(); MENU_SUBTITLE="clean backups - pick one to delete (q/Esc = done)"
    menu_select || return 0
    local target="${dirs[$MENU_RESULT]}"
    case "$target" in
      "$(opt_backup_root)"/opencode-config-*) : ;;
      *) opt_err "refusing to delete unexpected path: $target"; return 1 ;;
    esac
    ui_read_line "Delete $target ? [y/N] " ans
    case "$ans" in
      y|Y|yes) rm -rf "$target" && opt_log "deleted: $target" ;;
      *) opt_log "kept: $target" ;;
    esac
  done
}
