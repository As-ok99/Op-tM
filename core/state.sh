#!/usr/bin/env bash
# core/state.sh - pinned versions, real on-machine state probes, shared
# filesystem helpers. Menu statuses MUST come from here (never hardcoded).

OPTM_PINNED_OPENCODE_VERSION="1.19.6-v1.f4e363c8"
OPTM_OC_DEV_VERSION="2.6.6-dev.12296222"
OPTM_OC_119_SHA256="fe065fcbec194a5c42b0234172046f33833864f66b57e31eac111b5548480c41"
OPTM_OC_266_SHA256="36fd60cffc6cc54440b50857ab6c235f3273aa57811da31e011e30d4ed143f5a"
OPTM_PINNED_PLUGIN="oh-my-openagent@5.1.154"
OPTM_PINNED_CHROME="chrome-devtools-mcp@1.17.0"
OPTM_PINNED_FETCH="@tokenizin/mcp-npx-fetch@1.0.0"
OPTM_OPENCODE_INSTALL_URL="https://raw.githubusercontent.com/bd-loser/opencode-bionic/main/install.sh"
OPTM_OPENCODE_REPO_SLUG="bd-loser/opencode-bionic"
OPTM_OPENCODE_DEB_BASE="https://github.com/bd-loser/opencode-bionic/releases/download"
OPTM_REPO_SLUG="As-ok99/Op-tM"

opt_oc_dir()  { printf '%s' "$HOME/.config/opencode"; }
opt_omo_dir() { printf '%s' "$HOME/.omo"; }
opt_backup_root() { printf '%s' "$HOME/backups"; }
opt_bin_dir() { printf '%s' "$HOME/bin"; }

# Termux re = same Termux codebase under a different Android package
# (com.termux.re), so $PREFIX differs and the stock bionic .deb payload path
# (data/data/com.termux/...) does not land in this app's prefix.
# Single environment probe used by menu routing, doctor and status.
# $PREFIX is authoritative; TERMUX_APP__PACKAGE_NAME is the fallback
# (some launchers set it even when PREFIX is customised). Prints one of:
#   termux-re  com.termux.re (custom prefix, RE apt repo)
#   termux     com.termux (official Termux)
#   other      desktop Linux / sandbox / unknown
opt_env_type() {
  case "${PREFIX:-}" in
    */com.termux.re/files/usr) printf 'termux-re'; return ;;
    */com.termux/files/usr) printf 'termux'; return ;;
  esac
  case "${TERMUX_APP__PACKAGE_NAME:-}" in
    com.termux.re) printf 'termux-re' ;;
    com.termux) printf 'termux' ;;
    *) printf 'other' ;;
  esac
}

opt_is_termux_re() {
  [ "$(opt_env_type)" = "termux-re" ]
}

state_oc_termux_re() {
  if opt_is_termux_re; then state_opencode; else printf 'termux-re only'; fi
}

ensure_dirs() {
  mkdir -p "$(opt_oc_dir)" "$(opt_omo_dir)" "$(opt_backup_root)" "$(opt_bin_dir)" \
           "$(opt_oc_dir)/skills/skill-creator" "$(opt_oc_dir)/oh-my-openagent"
}

check_disk() {
  local avail_kb
  df -h "$HOME" 2>/dev/null || df -h . || true
  avail_kb="$(df -k "$HOME" 2>/dev/null | awk 'NR==2{print $4}')"
  if [ -n "${avail_kb:-}" ] && [ "$avail_kb" -lt 2097152 ] 2>/dev/null; then
    opt_warn "less than ~2 GiB free ($avail_kb KiB). Free space before installing (curl (23) risk)."
  fi
}

# write_if_changed <dest> (content on stdin): atomic-ish, idempotent.
write_if_changed() {
  local dest="$1" tmp
  tmp="$(mktemp)"
  cat > "$tmp"
  if [ -f "$dest" ] && cmp -s "$tmp" "$dest"; then
    rm -f "$tmp"; opt_log "unchanged: $dest"
  else
    mkdir -p "$(dirname "$dest")"; mv "$tmp" "$dest"; chmod 600 "$dest" 2>/dev/null || true
    opt_log "wrote: $dest"
  fi
}

# opencode --version spawns the 243MB binary (~1.2s on this device) and
# build_menu probes it 3x per redraw, so the result is memoized per
# process. _state_prime_opencode_cache MUST be called bare (not in $())
# to populate the current shell; $(...) subshells then inherit the warm
# cache. Anything that installs/replaces the binary must call
# _state_reset_opencode_cache afterwards (setup_oc branches and the menu
# run_action wrapper do).
_OPTM_OC_VERSION_CACHE=""
_OPTM_OC_VERSION_CACHED=0

_state_prime_opencode_cache() {
  [ "$_OPTM_OC_VERSION_CACHED" = "1" ] && return 0
  local v=""
  if command -v opencode >/dev/null 2>&1; then
    v="$(opencode --version 2>/dev/null | head -n 1 | tr -d ' \r')"
  fi
  _OPTM_OC_VERSION_CACHE="$v"
  _OPTM_OC_VERSION_CACHED=1
}

_state_reset_opencode_cache() {
  _OPTM_OC_VERSION_CACHE=""
  _OPTM_OC_VERSION_CACHED=0
}

state_opencode_version() {
  [ "$_OPTM_OC_VERSION_CACHED" = "1" ] || _state_prime_opencode_cache
  printf '%s' "$_OPTM_OC_VERSION_CACHE"
}

state_opencode() {
  local v; v="$(state_opencode_version)"
  if [ -z "$v" ]; then printf 'not set'
  elif [ "$v" = "$OPTM_PINNED_OPENCODE_VERSION" ]; then printf 'installed'
  else printf 'mismatch %s' "$v"; fi
}

state_plugin() {
  local f; f="$(opt_oc_dir)/opencode.jsonc"
  if [ ! -f "$f" ]; then printf 'not set'; return; fi
  if grep -qF "$OPTM_PINNED_PLUGIN" "$f"; then printf 'pinned'
  elif grep -q 'oh-my-openagent@latest' "$f"; then printf '@latest'
  elif grep -q 'oh-my-openagent' "$f"; then printf 'present'
  else printf 'not set'; fi
}

state_env() {
  local f mode val; f="$(opt_oc_dir)/.env"
  [ -f "$f" ] || { printf 'not set'; return; }
  mode="$(stat -c '%a' "$f" 2>/dev/null || echo '?')"
  val="$(grep -E '^CONTEXT7_API_KEY=' "$f" 2>/dev/null | head -n1 | cut -d= -f2-)"
  case "$val" in
    changeme*) printf 'placeholder' ;;
    '') printf 'empty' ;;
    *) if [ "$mode" = "600" ]; then printf 'set'; else printf 'set (mode %s)' "$mode"; fi ;;
  esac
}

state_mcp() {
  local f n=0; f="$(opt_oc_dir)/opencode.jsonc"
  [ -f "$f" ] || { printf 'not set'; return; }
  for s in '"chrome-devtools"' '"fetch"' '"context7"'; do
    grep -q "$s" "$f" && n=$((n + 1))
  done
  printf '%s/3' "$n"
}

state_skills() {
  local f; f="$(opt_oc_dir)/skills/skill-creator/SKILL.md"
  if [ -f "$f" ] && head -c 200 "$f" | grep -q 'name: skill-creator'; then printf 'installed'
  elif [ -f "$f" ]; then printf 'present?'
  else printf 'not set'; fi
}

state_models() { # "n/20" free models, or "-" when unparseable
  OPT_OC_DIR="$(opt_oc_dir)" OPT_OMO_DIR="$(opt_omo_dir)" python3 - <<'PYEOF' 2>/dev/null || printf '-'
import json, os, pathlib, re
def strip(t):
    out=[]; i=0; s=False; e=False
    while i < len(t):
        c=t[i]
        if s:
            out.append(c)
            if e: e=False
            elif c=="\\": e=True
            elif c=='"': s=False
            i+=1
        elif c=='"': s=True; out.append(c); i+=1
        elif c=="/" and i+1<len(t) and t[i+1]=="/":
            while i<len(t) and t[i]!="\n": i+=1
        else: out.append(c); i+=1
    return "".join(out)
def load(p): return json.loads(strip(pathlib.Path(p).read_text()))
allowed={"opencode/muse-ember-1.1-free","opencode/big-pickle","opencode/subq-savant-1.4-free","opencode/deepseek-v4.1-flash-free","opencode/nemotron-3.5-super-vl-free"}
try:
    oc=load(os.path.join(os.environ["OPT_OC_DIR"],"opencode.jsonc"))
    omo=load(os.path.join(os.environ["OPT_OMO_DIR"],"omo.jsonc"))["[opencode]"]
    models=([oc.get("model"),oc.get("small_model")]
    + [v.get("model") for v in omo.get("agents",{}).values()]
    + [v.get("model") for v in omo.get("categories",{}).values()])
    print(f"{sum(1 for m in models if m in allowed)}/{len(models)}")
except Exception:
    print("-")
PYEOF
}

state_backup_latest() {
  local d; d="$(ls -d "$(opt_backup_root)"/opencode-config-* 2>/dev/null | sort | tail -n1)"
  if [ -n "$d" ]; then basename "$d" | sed 's/opencode-config-//'
  else printf 'none'; fi
}

state_backup_count() {
  ls -d "$(opt_backup_root)"/opencode-config-* 2>/dev/null | wc -l | tr -d ' '
}

# Official API-key page per provider id (as reported by `opencode models`).
# Empty for opencode itself: OpenCode Free models need no API key.
opt_key_url() {
  case "${1:-}" in
    anthropic) printf 'https://console.anthropic.com/settings/keys' ;;
    openai) printf 'https://platform.openai.com/api-keys' ;;
    google|gemini) printf 'https://aistudio.google.com/apikey' ;;
    openrouter) printf 'https://openrouter.ai/keys' ;;
    groq) printf 'https://console.groq.com/keys' ;;
    deepseek) printf 'https://platform.deepseek.com/api_keys' ;;
    mistral) printf 'https://console.mistral.ai/api-keys' ;;
    xai) printf 'https://console.x.ai/' ;;
    togetherai|together) printf 'https://api.together.ai/settings/api-keys' ;;
    fireworks) printf 'https://app.fireworks.ai/' ;;
    context7) printf 'https://context7.com/dashboard' ;;
    *) printf '' ;;
  esac
}

opt_key_label() {
  case "${1:-}" in
    anthropic) printf 'Anthropic' ;;
    openai) printf 'OpenAI' ;;
    google|gemini) printf 'Gemini (Google AI Studio)' ;;
    openrouter) printf 'OpenRouter' ;;
    groq) printf 'Groq' ;;
    deepseek) printf 'DeepSeek' ;;
    mistral) printf 'Mistral' ;;
    xai) printf 'xAI' ;;
    togetherai|together) printf 'Together' ;;
    fireworks) printf 'Fireworks' ;;
    context7) printf 'Context7' ;;
    opencode) printf 'OpenCode Free (no key needed)' ;;
    *) printf '%s' "${1:-}" ;;
  esac
}
