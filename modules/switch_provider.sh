#!/usr/bin/env bash
# modules/switch_provider.sh - change ONE model slug at a time (backup first, then validate yourself).

opt_switch_provider() {
  local labels=('opencode.jsonc: model' 'opencode.jsonc: small_model') specs=('top:model' 'top:small_model') n
  for n in sisyphus hephaestus oracle explore multimodal-looker prometheus metis momus atlas sisyphus-junior; do
    labels+=("agent: $n"); specs+=("agent:$n")
  done
  for n in visual-engineering ultrabrain deep artistry quick unspecified-low unspecified-high writing; do
    labels+=("category: $n"); specs+=("category:$n")
  done
  MENU_ITEMS=("${labels[@]}"); MENU_STATUS=(); MENU_SUBTITLE="switch provider - pick one slot, then type the new slug"
  menu_select || { opt_log "switch cancelled"; return 0; }
  local spec="${specs[$MENU_RESULT]}" slug='' tmp='' old=''
  ui_read_line "New model slug for ${labels[$MENU_RESULT]} (e.g. provider/model-id): " slug
  case "$slug" in */*) : ;; *) opt_warn "slug must look like provider/model-id - nothing changed"; return 0 ;; esac
  case "$slug" in *[!A-Za-z0-9_./-]*) opt_warn "slug contains invalid characters - nothing changed"; return 0 ;; esac
  backup_before_write
  tmp="$(mktemp)"
  old="$(OPT_SPEC="$spec" OPT_SLUG="$slug" OPT_TMP="$tmp" \
  OPT_OC="$(opt_oc_dir)/opencode.jsonc" OPT_OMO="$(opt_omo_dir)/omo.jsonc" python3 - <<'PYEOF'
import os, pathlib, re, sys
raw = os.environ["OPT_SPEC"]; kind, rest = raw.split(":", 1); slug = os.environ["OPT_SLUG"]
def run(path, fn):
    t = pathlib.Path(path).read_text(); new, old = fn(t)
    if old is None: sys.exit("slot not found")
    pathlib.Path(os.environ["OPT_TMP"]).write_text(new); print(old)
if kind == "top":
    def fn(t):
        m = re.search(r'"%s"\s*:\s*"([^"]+)"' % rest, t)
        return (t[:m.start(1)] + slug + t[m.end(1):], m.group(1)) if m else (t, None)
    run(os.environ["OPT_OC"], fn)
else:
    def fn(t):
        m = re.search(r'"%s"\s*:\s*\{' % re.escape(rest), t)
        if not m: return t, None
        mm = re.search(r'"model"\s*:\s*"([^"]+)"', t[m.start():m.start() + 800])
        if not mm: return t, None
        a = m.start() + mm.start(1); b = m.start() + mm.end(1)
        return t[:a] + slug + t[b:], mm.group(1)
    run(os.environ["OPT_OMO"], fn)
PYEOF
)" || { rm -f "$tmp"; opt_err "switch failed - nothing written"; return 1; }
  case "$spec" in top:*) cat "$tmp" | write_if_changed "$(opt_oc_dir)/opencode.jsonc" ;; *) cat "$tmp" | write_if_changed "$(opt_omo_dir)/omo.jsonc" ;; esac
  rm -f "$tmp"
  opt_log "changed $spec: $old -> $slug"
  opt_warn "run validate next; non-opencode-free slugs fail the Free-model check by design (update ALLOWED set + guide together)"
}
