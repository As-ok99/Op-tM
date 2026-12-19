#!/usr/bin/env bash
# modules/setup_plugin_omo.sh - oh-my-openagent pinned in opencode.jsonc (legacy
# singular "plugin" key), tui.json, and omo.jsonc. Surgical edit: never clobbers
# an existing opencode.jsonc wholesale.

opt_setup_plugin_omo() {
  local oc tmp
  backup_before_write
  oc="$(opt_oc_dir)/opencode.jsonc"
  cat "$OPTM_ROOT/assets/tui.json.template" | write_if_changed "$(opt_oc_dir)/tui.json"
  cat "$OPTM_ROOT/assets/omo.jsonc.template" | write_if_changed "$(opt_omo_dir)/omo.jsonc"
  cat "$OPTM_ROOT/assets/gitignore.template" | write_if_changed "$(opt_oc_dir)/.gitignore"
  if [ ! -f "$oc" ]; then
    cat "$OPTM_ROOT/assets/opencode.jsonc.template" | write_if_changed "$oc"
    return 0
  fi
  tmp="$(mktemp)"
  OPT_OC="$oc" OPT_TMP="$tmp" OPT_PIN="$OPTM_PINNED_PLUGIN" python3 - <<'PYEOF' || { rm -f "$tmp"; opt_err "plugin edit failed"; return 1; }
import os, pathlib, re
p = pathlib.Path(os.environ["OPT_OC"]); t = p.read_text()
pin = os.environ["OPT_PIN"]
new = '"plugin": [\n    "%s"\n  ]' % pin
if re.search(r'"plugin"\s*:\s*\[[^\]]*\]', t):
    t = re.sub(r'"plugin"\s*:\s*\[[^\]]*\]', new, t, count=1)
else:
    t = re.sub(r'^\{\s*\n', '{\n  %s,\n' % new, t, count=1)
# drop a stray "plugins" key produced by experiments: this binary needs "plugin"
t = re.sub(r'\n\s*"plugins"\s*:\s*\[[^\]]*\]\s*,', '\n', t, count=1)
pathlib.Path(os.environ["OPT_TMP"]).write_text(t)
PYEOF
  cat "$tmp" | write_if_changed "$oc"; rm -f "$tmp"
  opt_log "plugin pinned: $OPTM_PINNED_PLUGIN (tui.json + omo.jsonc written)"
}
