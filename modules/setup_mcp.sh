#!/usr/bin/env bash
# modules/setup_mcp.sh - ensure MCP servers chrome-devtools/fetch/context7 in
# opencode.jsonc by brace-matched block replacement from the template.
# Existing unrelated config and comments are preserved.

opt_setup_mcp() {
  local oc tmp
  backup_before_write
  oc="$(opt_oc_dir)/opencode.jsonc"
  if [ ! -f "$oc" ]; then
    cat "$OPTM_ROOT/assets/opencode.jsonc.template" | write_if_changed "$oc"
    opt_log "opencode.jsonc created from template (includes MCP servers)"
    return 0
  fi
  tmp="$(mktemp)"
  OPT_OC="$oc" OPT_TMP="$tmp" OPT_TPL="$OPTM_ROOT/assets/opencode.jsonc.template" python3 - <<'PYEOF' || { rm -f "$tmp"; opt_err "mcp edit failed"; return 1; }
import os, pathlib

def block(text, name):
    """Return (start_of_key, end_after_object) for "name": {...} via brace matching."""
    k = text.find('"%s"' % name)
    if k < 0: return None
    b = text.find('{', k)
    if b < 0: return None
    depth = 0; s = False; e = False; i = b
    while i < len(text):
        c = text[i]
        if s:
            if e: e = False
            elif c == '\\': e = True
            elif c == '"': s = False
        elif c == '"': s = True
        elif c == '{': depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0: return (k, i + 1)
        i += 1
    return None

def servers_open(text):
    k = text.find('"servers"')
    return text.find('{', k) if k >= 0 else -1

src = pathlib.Path(os.environ["OPT_OC"]).read_text()
tpl = pathlib.Path(os.environ["OPT_TPL"]).read_text()
for name in ("chrome-devtools", "fetch", "context7"):
    tb = block(tpl, name)
    if not tb: continue
    entry = tpl[tb[0]:tb[1]]
    sb = block(src, name)
    if sb:
        src = src[:sb[0]] + entry + src[sb[1]:]
    else:
        at = servers_open(src)
        if at < 0: raise SystemExit("no mcp.servers object found")
        src = src[:at + 1] + "\n      " + entry + "," + src[at + 1:]
pathlib.Path(os.environ["OPT_TMP"]).write_text(src)
PYEOF
  cat "$tmp" | write_if_changed "$oc"; rm -f "$tmp"
  opt_log "MCP servers ensured (chrome-devtools@pinned :9222, fetch@pinned, context7 env-ref)"
}
