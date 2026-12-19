#!/usr/bin/env bash
# modules/setup_env.sh - API-key table (10 providers), live set/not-set status,
# then optionally write ONE chosen key into ~/.config/opencode/.env (600).
# OpenCode Free needs no key at all; context7 MCP needs CONTEXT7_API_KEY.
# Never prints an existing key. Idempotent; backs up before modifying .env.

_ENV_NAMES=(Context7 Anthropic OpenAI Gemini OpenRouter Groq DeepSeek Mistral xAI Together/Fireworks)
_ENV_ALIASES=(context7 anthropic openai gemini openrouter groq deepseek mistral xai together)
_ENV_URLS=(
  "https://context7.com/dashboard"
  "https://console.anthropic.com/settings/keys"
  "https://platform.openai.com/api-keys"
  "https://aistudio.google.com/apikey"
  "https://openrouter.ai/keys"
  "https://console.groq.com/keys"
  "https://platform.deepseek.com/api_keys"
  "https://console.mistral.ai/api-keys"
  "https://console.x.ai/"
  "https://api.together.ai/settings/api-keys"
)
_ENV_VARS=(CONTEXT7_API_KEY ANTHROPIC_API_KEY OPENAI_API_KEY GEMINI_API_KEY OPENROUTER_API_KEY GROQ_API_KEY DEEPSEEK_API_KEY MISTRAL_API_KEY XAI_API_KEY TOGETHER_API_KEY)

_env_is_set() { # _env_is_set <VAR> <file> : non-empty, non-placeholder value
  [ -f "$2" ] || return 1
  local v
  v="$(grep -E "^$1=" "$2" 2>/dev/null | head -n1 | cut -d= -f2- | tr -d '"')"
  [ -n "$v" ] && [ "${v#changeme}" = "$v" ]
}

_env_status() { # _env_status <index> <file>
  if _env_is_set "${_ENV_VARS[$1]}" "$2"; then printf 'set'
  elif [ "$1" = "9" ] && _env_is_set FIREWORKS_API_KEY "$2"; then printf 'set (Fireworks)'
  else printf 'not set'; fi
}

_env_write_var() { # _env_write_var <VAR> <value> <file>
  local var="$1" val="$2" f="$3" tmp
  tmp="$(mktemp)"
  if [ -f "$f" ] && grep -qE "^${var}=" "$f"; then
    awk -v v="$var" -v val="$val" 'BEGIN{FS="="} $1==v{print v"="val; next} {print}' "$f" > "$tmp"
  else
    [ -f "$f" ] && cat "$f" > "$tmp"
    grep -qE "^${var}=" "$tmp" 2>/dev/null || printf '%s=%s\n' "$var" "$val" >> "$tmp"
  fi
  cat "$tmp" | write_if_changed "$f"; rm -f "$tmp"
}

opt_setup_env() {
  local envf i choice='' key='' idx=-1 alias lower
  envf="$(opt_oc_dir)/.env"
  ensure_dirs
  ui_title "API keys - where to get them, what is already set"
  ui_muted "  OpenCode Free (validated 20/20): no API key needed - run 'opencode auth login' only if you want an account."
  ui_muted "  Context7 MCP needs its key below. Keys live only in $envf (chmod 600, never commit)."
  printf '\n'
  for ((i = 0; i < ${#_ENV_NAMES[@]}; i++)); do
    printf '  %-18s %s\n' "${_ENV_NAMES[$i]}" "$(_env_status "$i" "$envf")"
    printf '    %s%s%s\n' "$UI_MUTED" "${_ENV_URLS[$i]}" "$UI_RESET"
    if [ "$i" = "9" ]; then printf '    %shttps://app.fireworks.ai/%s\n' "$UI_MUTED" "$UI_RESET"; fi
  done
  if [ ! -f "$envf" ]; then
    backup_before_write
    { printf '# https://context7.com/dashboard\n# PLACEHOLDER ONLY - replace with real keys locally. Never commit .env.\n# OpenCode Free models need no key. Set only the providers you actually use.\nCONTEXT7_API_KEY=changeme-set-real-key-in-local-env-only\n'; } | write_if_changed "$envf"
    opt_log "created placeholder .env (Context7)"
  fi
  chmod 600 "$envf" 2>/dev/null || true
  ui_read_line "Provider to set (name or env var, empty = skip): " choice
  [ -z "$choice" ] && { opt_log "no key changed (.env mode $(stat -c '%a' "$envf" 2>/dev/null || echo '?'))"; return 0; }
  lower="$(printf '%s' "$choice" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
  for ((i = 0; i < ${#_ENV_ALIASES[@]}; i++)); do
    alias="${_ENV_ALIASES[$i]}"
    case "$lower" in
      "$alias"|"${_ENV_VARS[$i],,}") idx="$i" ;;
      fireworks) idx=9 ;;
      google) idx=3 ;;
    esac
  done
  if [ "$idx" -lt 0 ]; then opt_warn "unknown provider '$choice' - nothing changed (try: context7 anthropic openai gemini openrouter groq deepseek mistral xai together fireworks)"; return 0; fi
  backup_before_write
  if [ "$idx" = "9" ]; then
    ui_read_secret "TOGETHER_API_KEY (empty = skip): " key
    [ -n "$key" ] && _env_write_var TOGETHER_API_KEY "$key" "$envf" && opt_log "TOGETHER_API_KEY written (not shown)"
    ui_read_secret "FIREWORKS_API_KEY (empty = skip): " key
    [ -n "$key" ] && _env_write_var FIREWORKS_API_KEY "$key" "$envf" && opt_log "FIREWORKS_API_KEY written (not shown)"
  else
    ui_read_secret "${_ENV_VARS[$idx]} for ${_ENV_NAMES[$idx]} (empty = skip): " key
    if [ -n "$key" ]; then
      _env_write_var "${_ENV_VARS[$idx]}" "$key" "$envf"
      opt_log "${_ENV_VARS[$idx]} written (not shown)"
    else
      opt_log "empty input - kept existing value"
    fi
  fi
  chmod 600 "$envf" 2>/dev/null || true
  opt_log ".env mode $(stat -c '%a' "$envf" 2>/dev/null || echo '?') (expect 600) - restart opencode/op-tm to pick up new keys"
}
