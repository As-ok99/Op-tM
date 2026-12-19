#!/usr/bin/env bash
# modules/validate.sh - validate pinned versions, 20/20 Free models, .env 600,
# .gitignore, SKILL.md frontmatter. Read-only.

opt_validate() {
  local fail=0 f
  for f in "$(opt_oc_dir)/opencode.jsonc" "$(opt_oc_dir)/tui.json" "$(opt_oc_dir)/.gitignore" "$(opt_oc_dir)/.env" "$(opt_omo_dir)/omo.jsonc" "$(opt_oc_dir)/skills/skill-creator/SKILL.md"; do
    if [ -f "$f" ]; then ui_ok "exists $f"; else ui_fail "missing $f"; fail=1; fi
  done
  if ! command -v python3 >/dev/null 2>&1; then
    ui_fail "python3 not found (needed for JSONC validation)"; fail=1
  else
    OPT_OC_DIR="$(opt_oc_dir)" OPT_OMO_DIR="$(opt_omo_dir)" \
    OPT_PIN_PLUGIN="$OPTM_PINNED_PLUGIN" OPT_PIN_CHROME="$OPTM_PINNED_CHROME" OPT_PIN_FETCH="$OPTM_PINNED_FETCH" \
    python3 - <<'PYEOF' || fail=1
import json, os, pathlib, sys
oc_dir = pathlib.Path(os.environ["OPT_OC_DIR"]); omo_dir = pathlib.Path(os.environ["OPT_OMO_DIR"])
failures = []
def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + ((" - " + detail) if detail and not ok else ""))
    if not ok: failures.append(name)
def strip(text):
    out=[]; i=0; s=False; e=False
    while i < len(text):
        c=text[i]
        if s:
            out.append(c)
            if e: e=False
            elif c=="\\": e=True
            elif c=='"': s=False
            i+=1
        elif c=='"': s=True; out.append(c); i+=1
        elif c=="/" and i+1<len(text) and text[i+1]=="/":
            while i<len(text) and text[i]!="\n": i+=1
        else: out.append(c); i+=1
    return "".join(out)
def load(p): return json.loads(strip(p.read_text()))
ALLOWED={"opencode/muse-ember-1.1-free","opencode/big-pickle","opencode/subq-savant-1.4-free","opencode/deepseek-v4.1-flash-free","opencode/nemotron-3.5-super-vl-free"}
try:
    oc=load(oc_dir/"opencode.jsonc")
    check("opencode.jsonc parses + schema url", oc.get("$schema")=="https://opencode.ai/config.json")
    check("model/small_model are OpenCode Free", oc.get("model") in ALLOWED and oc.get("small_model") in ALLOWED, str([oc.get("model"),oc.get("small_model")]))
    check("plugin key pinned (legacy singular)", oc.get("plugin")==[os.environ["OPT_PIN_PLUGIN"]] and "plugins" not in oc, str(oc.get("plugin")))
    sv=oc.get("mcp",{}).get("servers",{})
    cc=" ".join(sv.get("chrome-devtools",{}).get("command",[]))
    check("chrome-devtools pinned + :9222", os.environ["OPT_PIN_CHROME"] in cc and "127.0.0.1:9222" in cc, cc)
    fc=" ".join(sv.get("fetch",{}).get("command",[]))
    check("mcp-npx-fetch pinned", os.environ["OPT_PIN_FETCH"] in fc, fc)
    check("context7 uses {env:CONTEXT7_API_KEY}", sv.get("context7",{}).get("headers",{}).get("CONTEXT7_API_KEY")=="{env:CONTEXT7_API_KEY}")
    check("no @latest in opencode.jsonc", "@latest" not in (oc_dir/"opencode.jsonc").read_text())
except Exception as ex: check("opencode.jsonc valid", False, str(ex))
try:
    tui=load(oc_dir/"tui.json")
    check("tui.json plugin pinned", tui.get("plugin")==[os.environ["OPT_PIN_PLUGIN"]], str(tui.get("plugin")))
except Exception as ex: check("tui.json valid", False, str(ex))
models=[]
try:
    top=load(omo_dir/"omo.jsonc"); omo=top.get("[opencode]",{})
    ag=omo.get("agents",{}); ct=omo.get("categories",{})
    check("omo agents=10 categories=8", len(ag)==10 and len(ct)==8, f"agents={len(ag)} categories={len(ct)}")
    for sec in (ag,ct):
        for _k,v in sec.items(): models.append(v.get("model"))
    check("omo _migrations reasoning-unification", "2026-08-reasoning-unification" in top.get("_migrations",[]))
except Exception as ex: check("omo.jsonc valid", False, str(ex))
ocm=[]
try:
    o2=load(oc_dir/"opencode.jsonc"); ocm=[o2.get("model"),o2.get("small_model")]
except Exception: pass
allm=ocm+models
check("20/20 model slots present", len(allm)==20, f"count={len(allm)}")
check("20/20 models OpenCode Free", all(m in ALLOWED for m in allm), str(set(allm)-ALLOWED))
try:
    gi=(oc_dir/".gitignore").read_text().splitlines()
    check(".gitignore ignores .env + *.bak*", ".env" in gi and "*.bak*" in gi, str(gi))
except Exception as ex: check(".gitignore readable", False, str(ex))
try:
    ep=oc_dir/".env"; mode=ep.stat().st_mode & 0o777
    has=any(l.startswith("CONTEXT7_API_KEY=") and l.split("=",1)[1].strip() for l in ep.read_text().splitlines())
    check(".env mode 600 + key present (placeholder ok)", mode==0o600 and has, f"mode={oct(mode)} has={has}")
except Exception as ex: check(".env valid", False, str(ex))
try:
    sk=(oc_dir/"skills/skill-creator/SKILL.md").read_text()
    check("skill-creator SKILL.md frontmatter", sk.startswith("---") and "name: skill-creator" in sk[:600])
except Exception as ex: check("SKILL.md valid", False, str(ex))
if failures: print(f"VALIDATE FAIL ({len(failures)}): {failures}"); sys.exit(1)
print("VALIDATE PASS (20/20 Free models, pinned versions, .env 600)")
PYEOF
  fi
  local ver; ver="$(state_opencode_version)"
  if [ -z "$ver" ]; then
    if [ "${OPTM_ALLOW_MISSING_OPENCODE:-0}" = "1" ]; then ui_warnline "opencode not found (allowed: OPTM_ALLOW_MISSING_OPENCODE=1, e.g. CI)"
    else ui_fail "opencode not found in PATH"; fail=1; fi
  elif [ "$ver" = "$OPTM_PINNED_OPENCODE_VERSION" ]; then ui_ok "opencode --version == $OPTM_PINNED_OPENCODE_VERSION"
  else ui_fail "opencode --version is $ver, expected $OPTM_PINNED_OPENCODE_VERSION"; fail=1; fi
  [ "$fail" = "0" ] && opt_log "validate: OK" || opt_warn "validate: FAILURES above"
  return "$fail"
}
