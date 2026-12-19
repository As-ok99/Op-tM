#!/usr/bin/env bash
# modules/switch_provider.sh - interactive provider/model switcher.
# Flow: `opencode models` grouped by provider -> pick provider -> pick model ->
# pick target slot (one of 20, or all 20) -> confirm -> backup -> apply -> validate.
# Falls back to typed-slug entry when `opencode models` yields nothing.

_SWITCH_FREE="opencode/muse-ember-1.1-free opencode/big-pickle opencode/subq-savant-1.4-free opencode/deepseek-v4.1-flash-free opencode/nemotron-3.5-super-vl-free"

_switch_current() { # prints: spec<TAB>label<TAB>current-slug  (20 lines)
  OPT_OC="$(opt_oc_dir)/opencode.jsonc" OPT_OMO="$(opt_omo_dir)/omo.jsonc" python3 - <<'PYEOF' 2>/dev/null
import json, os, pathlib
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
try:
    oc=load(os.environ["OPT_OC"]); omo=load(os.environ["OPT_OMO"])["[opencode]"]
    print("top:model\tmodel\t%s" % oc.get("model","?"))
    print("top:small_model\tsmall_model\t%s" % oc.get("small_model","?"))
    for sec in ("agents","categories"):
        for name,v in omo.get(sec,{}).items():
            print("%s:%s\t%s %s\t%s" % (sec[:-1], name, sec[:-1], name, v.get("model","?")))
except Exception:
    pass
PYEOF
}

_switch_pick_slot() { # echoes chosen spec; sets _SWITCH_OLD for preview; 1 = cancel
  local labels=('all 20 slots') specs=('all') statuses=('20 slots') line spec label slug short
  while IFS="$(printf '\t')" read -r spec label slug; do
    [ -n "$spec" ] || continue
    labels+=("$label"); specs+=("$spec"); short="${slug:0:20}"; statuses+=("$short")
  done < <(_switch_current)
  if [ "${#specs[@]}" -lt 2 ]; then # config unreadable: bare labels, manual slugs still work via python edit
    local n
    for n in model small_model; do labels+=("$n"); specs+=("top:$n"); statuses+=("?"); done
    for n in sisyphus hephaestus oracle explore multimodal-looker prometheus metis momus atlas sisyphus-junior; do labels+=("agent $n"); specs+=("agent:$n"); statuses+=("?"); done
    for n in visual-engineering ultrabrain deep artistry quick unspecified-low unspecified-high writing; do labels+=("category $n"); specs+=("category:$n"); statuses+=("?"); done
  fi
  MENU_ITEMS=("${labels[@]}"); MENU_STATUS=("${statuses[@]}")
  MENU_SUBTITLE="target slot (status = current slug)"
  menu_select || return 1
  _SWITCH_SPEC="${specs[$MENU_RESULT]}"
}

_switch_preview() { # _switch_preview <spec> <slug> -> prints old value(s)
  OPT_SPEC="$_SWITCH_SPEC" OPT_SLUG="$2" \
  OPT_OC="$(opt_oc_dir)/opencode.jsonc" OPT_OMO="$(opt_omo_dir)/omo.jsonc" python3 - <<'PYEOF' 2>/dev/null || printf '?'
import os, pathlib, re, sys
spec, slug = os.environ["OPT_SPEC"], os.environ["OPT_SLUG"]
def models_of(path):
    return re.findall(r'"(?:model|small_model)"\s*:\s*"([^"]+)"', pathlib.Path(path).read_text())
if spec == "all":
    vals = models_of(os.environ["OPT_OC"]) + re.findall(r'"model"\s*:\s*"([^"]+)"', pathlib.Path(os.environ["OPT_OMO"]).read_text())
    print("%s distinct -> %s (%d slots)" % (", ".join(sorted(set(vals))), slug, len(vals)))
elif spec.startswith("top:"):
    m = re.search(r'"%s"\s*:\s*"([^"]+)"' % spec[4:], pathlib.Path(os.environ["OPT_OC"]).read_text())
    print("%s -> %s" % (m.group(1) if m else "?", slug))
else:
    kind, name = spec.split(":", 1)
    t = pathlib.Path(os.environ["OPT_OMO"]).read_text()
    m = re.search(r'"%s"\s*:\s*\{' % re.escape(name), t)
    mm = re.search(r'"model"\s*:\s*"([^"]+)"', t[m.start():m.start()+800]) if m else None
    print("%s -> %s" % (mm.group(1) if mm else "?", slug))
PYEOF
}

_switch_apply() { # _switch_apply <slug> <tmp_oc> <tmp_omo>
  OPT_SPEC="$_SWITCH_SPEC" OPT_SLUG="$1" OPT_TMP_OC="$2" OPT_TMP_OMO="$3" \
  OPT_OC="$(opt_oc_dir)/opencode.jsonc" OPT_OMO="$(opt_omo_dir)/omo.jsonc" python3 - <<'PYEOF'
import os, pathlib, re, sys
spec, slug = os.environ["OPT_SPEC"], os.environ["OPT_SLUG"]
ocp, omop = pathlib.Path(os.environ["OPT_OC"]), pathlib.Path(os.environ["OPT_OMO"])
def put(path, text, kind):
    tmp = os.environ["OPT_TMP_OC" if kind == "oc" else "OPT_TMP_OMO"]
    if tmp: pathlib.Path(tmp).write_text(text)
def one(text, keypat):
    m = re.search(keypat, text)
    if not m: sys.exit("slot not found")
    return text[:m.start(1)] + slug + text[m.end(1):]
if spec == "all":
    t = ocp.read_text()
    t = one(t, r'"model"\s*:\s*"([^"]+)"'); t = one(t, r'"small_model"\s*:\s*"([^"]+)"')
    put(ocp, t, "oc")
    t2, n = re.subn(r'("model"\s*:\s*")[^"]+(")', r'\g<1>%s\g<2>' % slug, omop.read_text())
    if n == 0: sys.exit("no omo model slots")
    put(omop, t2, "omo"); print("omo slots updated: %d" % n)
elif spec.startswith("top:"):
    put(ocp, one(ocp.read_text(), r'"%s"\s*:\s*"([^"]+)"' % spec[4:]), "oc")
else:
    _kind, name = spec.split(":", 1); t = omop.read_text()
    m = re.search(r'"%s"\s*:\s*\{' % re.escape(name), t)
    if not m: sys.exit("slot not found")
    mm = re.search(r'"model"\s*:\s*"([^"]+)"', t[m.start():m.start()+800])
    if not mm: sys.exit("slot not found")
    a = m.start() + mm.start(1); b = m.start() + mm.end(1)
    put(omop, t[:a] + slug + t[b:], "omo")
PYEOF
}

opt_switch_provider() {
  local all_models='' line prov model slug='' ans='' preview=''
  if command -v opencode >/dev/null 2>&1; then
    all_models="$(timeout 60 opencode models 2>/dev/null | grep -E '^[A-Za-z0-9_.-]+/[^[:space:]]+$' || true)"
  fi
  if [ -z "$all_models" ]; then
    opt_warn "no models from 'opencode models' (opencode missing or not logged in) - falling back to typed slug"
    _switch_pick_slot || { opt_log "switch cancelled"; return 0; }
    ui_read_line "New model slug (provider/model-id): " slug
    case "$slug" in */*) : ;; *) opt_warn "slug must look like provider/model-id - nothing changed"; return 0 ;; esac
  else
    # 1) provider picker (grouped, order as reported by opencode)
    local providers=() counts=() seen="" p
    while IFS= read -r line; do
      p="${line%%/*}"
      case " $seen " in *" $p "*) : ;; *) seen="$seen $p"; providers+=("$p") ;; esac
    done <<< "$all_models"
    local statuses=()
    for p in "${providers[@]}"; do
      local c; c="$(printf '%s\n' "$all_models" | grep -c "^$p/")"
      statuses+=("$c models")
    done
    MENU_ITEMS=("${providers[@]}"); MENU_STATUS=("${statuses[@]}"); MENU_SUBTITLE="switch provider - pick a provider"
    menu_select || { opt_log "switch cancelled"; return 0; }
    local chosen_provider="${providers[$MENU_RESULT]}"
    # 2) model picker within provider
    local models=() mstatus=()
    while IFS= read -r line; do
      case "$line" in "$chosen_provider"/*) models+=("$line") ;;
      esac
    done <<< "$all_models"
    for line in "${models[@]}"; do
      case " $_SWITCH_FREE " in *" $line "*) mstatus+=("free") ;; *) mstatus+=("") ;; esac
    done
    MENU_ITEMS=("${models[@]}"); MENU_STATUS=("${mstatus[@]}"); MENU_SUBTITLE="$chosen_provider models (free = validated Free set)"
    menu_select || { opt_log "switch cancelled"; return 0; }
    slug="${models[$MENU_RESULT]}"
    # 3) slot picker
    _switch_pick_slot || { opt_log "switch cancelled"; return 0; }
    _SWITCH_PROVIDER="$chosen_provider"
  fi
  case "$slug" in
    *[!A-Za-z0-9_./-]*) opt_warn "slug contains invalid characters - nothing changed"; return 0 ;;
  esac
  # Login / API-key guidance for the chosen provider (printed where it stays
  # visible: right before the preview + confirmation prompt).
  local _prov="${_SWITCH_PROVIDER:-${slug%%/*}}" _kurl _klabel
  _kurl="$(opt_key_url "$_prov")"; _klabel="$(opt_key_label "$_prov")"
  if [ "$_prov" = "opencode" ]; then
    opt_log "Provider opencode (OpenCode Free): no API key needed for Free models - 'opencode auth login' is optional, only if you want an account."
  else
    ui_warnline "Provider $_prov may require login before use: run 'opencode auth login' and choose $_prov (or set its API key in ~/.config/opencode/.env via setup env)."
    if [ -n "$_kurl" ]; then opt_log "Get a $_klabel API key: $_kurl"; else opt_log "No official key-page mapping for '$_prov' yet - use 'opencode auth login'."; fi
  fi
  preview="$(_switch_preview "$_SWITCH_SPEC" "$slug")"
  opt_log "switch preview: $preview"
  ui_read_line "Apply this change? [y/N] " ans
  case "$ans" in y|Y|yes) : ;; *) opt_log "switch cancelled - nothing changed"; return 0 ;; esac
  backup_before_write
  local tmp_oc='' tmp_omo=''
  case "$_SWITCH_SPEC" in
    all) tmp_oc="$(mktemp)"; tmp_omo="$(mktemp)" ;;
    top:*) tmp_oc="$(mktemp)" ;;
    *) tmp_omo="$(mktemp)" ;;
  esac
  _switch_apply "$slug" "$tmp_oc" "$tmp_omo" || { rm -f "$tmp_oc" "$tmp_omo"; opt_err "switch failed - nothing written"; return 1; }
  [ -n "$tmp_oc" ] && cat "$tmp_oc" | write_if_changed "$(opt_oc_dir)/opencode.jsonc"
  [ -n "$tmp_omo" ] && cat "$tmp_omo" | write_if_changed "$(opt_omo_dir)/omo.jsonc"
  rm -f "$tmp_oc" "$tmp_omo"
  opt_log "switched: $preview"
  opt_log "runbook: validate follows automatically"
  opt_validate
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    opt_warn "validate FAILED after switch (expected when the new provider is outside the validated OpenCode-Free set)."
    opt_warn "Backup kept at: ${LAST_BACKUP:-~/backups}. To widen the set, update the ALLOWED list in modules/validate.sh together with the guide."
    return "$rc"
  fi
  opt_log "switch + validate: OK"
}
