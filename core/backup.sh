#!/usr/bin/env bash
# core/backup.sh - do_backup / do_restore / list_backups / interactive restore picker.
# Backup layout (backward compatible): ~/backups/opencode-config-<ts>/{opencode/,omo.jsonc,MANIFEST.txt,SHA256SUMS.txt}

LAST_BACKUP=""
OPTM_BACKUP_DONE=""

do_backup() {
  ensure_dirs
  local ts dest
  ts="$(date +%Y%m%d-%H%M%S)"; dest="$(opt_backup_root)/opencode-config-$ts"
  [ -e "$dest" ] && dest="$dest-$$"
  mkdir -p "$dest/opencode"
  [ -d "$(opt_oc_dir)" ] && cp -a "$(opt_oc_dir)/." "$dest/opencode/"
  [ -f "$(opt_omo_dir)/omo.jsonc" ] && cp -a "$(opt_omo_dir)/omo.jsonc" "$dest/omo.jsonc"
  {
    printf 'backup_timestamp=%s\n' "$ts"
    printf 'source_opencode=%s\n' "$(opt_oc_dir)"
    printf 'source_omo=%s\n' "$(opt_omo_dir)/omo.jsonc"
    printf 'layout=opencode/ + omo.jsonc (compatible with backups/opencode-config-20261219-030225)\n'
    printf 'pinned_opencode=%s\n' "$OPTM_PINNED_OPENCODE_VERSION"
    printf 'pinned_plugin=%s\n' "$OPTM_PINNED_PLUGIN"
  } > "$dest/MANIFEST.txt"
  ( cd "$dest" && find . -type f ! -name 'SHA256SUMS.txt' ! -name 'MANIFEST.txt' -print | sort | xargs -r sha256sum ) > "$dest/SHA256SUMS.txt" 2>/dev/null || : > "$dest/SHA256SUMS.txt"
  if [ -s "$dest/SHA256SUMS.txt" ]; then
    { printf '# sha256 (verify: sha256sum -c SHA256SUMS.txt)\n'; cat "$dest/SHA256SUMS.txt"; } >> "$dest/MANIFEST.txt"
  fi
  [ -f "$dest/opencode/.env" ] && chmod 600 "$dest/opencode/.env" || true
  LAST_BACKUP="$dest"; OPTM_BACKUP_DONE=1
  opt_log "backup created: $dest"
  printf '%s\n' "$dest"
}

# backup_before_write: snapshot current config once per menu action (idempotent guard).
backup_before_write() {
  [ -n "${OPTM_BACKUP_DONE:-}" ] && return 0
  if [ -f "$(opt_oc_dir)/opencode.jsonc" ] || [ -f "$(opt_oc_dir)/tui.json" ] || [ -f "$(opt_omo_dir)/omo.jsonc" ]; then
    do_backup >/dev/null
    opt_log "pre-change backup: $LAST_BACKUP"
  fi
  OPTM_BACKUP_DONE=1
}

list_backups() {
  ls -1d "$(opt_backup_root)"/opencode-config-* 2>/dev/null | sort || true
}

do_restore() {
  local src="${1:-}"
  [ -n "$src" ] || { opt_err "restore requires <backup-dir>"; return 1; }
  [ -d "$src" ] || { opt_err "backup dir not found: $src"; return 1; }
  if [ -s "$src/SHA256SUMS.txt" ]; then
    opt_log "verifying sha256 sums in $src"
    ( cd "$src" && sha256sum -c SHA256SUMS.txt >/dev/null ) || { opt_err "sha256 verification FAILED - refusing to restore"; return 1; }
    opt_log "sha256 verification OK"
  else
    opt_warn "no SHA256SUMS.txt in $src (legacy backup?) - checking MANIFEST.txt only"
    [ -f "$src/MANIFEST.txt" ] && cat "$src/MANIFEST.txt" || true
  fi
  OPTM_BACKUP_DONE=""
  backup_before_write
  ensure_dirs
  if [ -d "$src/opencode" ]; then
    cp -a "$src/opencode/." "$(opt_oc_dir)/"; opt_log "restored $(opt_oc_dir) from $src/opencode"
  elif [ -f "$src/opencode.jsonc" ]; then
    cp -a "$src/opencode.jsonc" "$(opt_oc_dir)/opencode.jsonc"; opt_log "restored opencode.jsonc (flat layout)"
  else
    opt_err "no opencode/ tree or opencode.jsonc in $src"; return 1
  fi
  [ -f "$src/omo.jsonc" ] && cp -a "$src/omo.jsonc" "$(opt_omo_dir)/omo.jsonc" && opt_log "restored omo.jsonc"
  [ -f "$(opt_oc_dir)/.env" ] && chmod 600 "$(opt_oc_dir)/.env" || true
  opt_log "restore done from $src - run validate from the menu"
}

backup_pick_and_restore() {
  local items=() dirs=() d ans=''
  while IFS= read -r d; do [ -n "$d" ] && dirs+=("$d") && items+=("$(basename "$d")"); done < <(list_backups)
  if [ "${#dirs[@]}" -eq 0 ]; then opt_warn "no backups found in $(opt_backup_root)"; return 0; fi
  MENU_ITEMS=("${items[@]}"); MENU_STATUS=(); MENU_SUBTITLE="select a backup to restore (current config is backed up first)"
  menu_select || { opt_log "restore cancelled"; return 0; }
  local src="${dirs[$MENU_RESULT]}"
  ui_read_line "Restore $src ? [y/N] " ans
  case "$ans" in y|Y|yes) do_restore "$src" ;; *) opt_log "restore cancelled" ;; esac
}
