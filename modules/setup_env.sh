#!/usr/bin/env bash
# modules/setup_env.sh - create/edit .env placeholder only; never prints existing key.

opt_setup_env() {
  local envf ans key
  envf="$(opt_oc_dir)/.env"
  ensure_dirs
  if [ -f "$envf" ]; then
    opt_log "existing .env found (status: $(state_env)) - keeping it by default"
    if grep -q '^CONTEXT7_API_KEY=changeme' "$envf"; then
      ui_read_secret "Enter real CONTEXT7_API_KEY (empty = keep placeholder): " key
      if [ -n "$key" ]; then
        { printf '# https://context7.com/dashboard\nCONTEXT7_API_KEY=%s\n' "$key"; } | write_if_changed "$envf"
        opt_log "key updated (not shown)"
      else
        opt_log "placeholder kept - set a real key before using context7 MCP"
      fi
    else
      ui_read_line "Replace CONTEXT7_API_KEY? [y/N] " ans
      case "$ans" in
        y|Y|yes)
          ui_read_secret "Enter new CONTEXT7_API_KEY (empty = keep): " key
          if [ -n "$key" ]; then
            { printf '# https://context7.com/dashboard\nCONTEXT7_API_KEY=%s\n' "$key"; } | write_if_changed "$envf"
            opt_log "key updated (not shown)"
          fi ;;
        *) opt_log "key kept unchanged" ;;
      esac
    fi
  else
    backup_before_write
    { printf '# https://context7.com/dashboard\n# PLACEHOLDER ONLY - replace with your real key locally. Never commit .env.\nCONTEXT7_API_KEY=changeme-set-real-key-in-local-env-only\n'; } | write_if_changed "$envf"
    ui_read_secret "Enter real CONTEXT7_API_KEY now (empty = placeholder): " key
    if [ -n "$key" ]; then
      { printf '# https://context7.com/dashboard\nCONTEXT7_API_KEY=%s\n' "$key"; } | write_if_changed "$envf"
      opt_log "key written (not shown)"
    fi
  fi
  chmod 600 "$envf" 2>/dev/null || true
  opt_log ".env mode $(stat -c '%a' "$envf" 2>/dev/null || echo '?') (expect 600)"
}
