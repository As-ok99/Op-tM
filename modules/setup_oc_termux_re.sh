#!/usr/bin/env bash
# modules/setup_oc_termux_re.sh - OpenCode install for Termux re (com.termux.re) ONLY.
# The .deb from bd-loser/opencode-bionic carries payload path
# ./data/data/com.termux/files/usr/bin/opencode, so `dpkg -i` (what the bionic
# install.sh does) fails / lands outside $PREFIX on Termux re. This module
# instead verifies the .deb SHA256, extracts it, pre-runs the binary, backs
# up the current binary, then atomically copies the new one into
# $PREFIX/bin/opencode (the binary's interpreter is /system/bin/linker64, so
# it runs regardless of the build prefix; only its path in the .deb differs).
#
#   opt_setup_oc_termux_re [1|2|VERSION]    (no arg -> nested version menu)
#   op-tm setup-oc-termux-re [1|2|VERSION]  (CLI; menu item "setup oc termux re")
# .deb cache: $OPTM_ROOT/cache/ (gitignored) or $OPTM_OC_DEB_DIR if set;
# a cache miss downloads from $OPTM_OPENCODE_DEB_BASE/<tag>/<deb>.

_oc_re_sha256() { sha256sum "$1" | awk '{print $1}'; }

opt_setup_oc_termux_re() {
  local version_arg="${1:-${OPTM_TERMUX_RE_OPENCODE_VERSION:-}}"
  local cur version='' expect_sha='' tag='' deb='' url='' tmp='' deb_path='' source_desc=''
  local bin_src='' pre_ver='' backup='' new_bin='' new_ver='' cache_dir='' d='' sums=''

  if [ "${OPTM_SKIP_OPENCODE:-0}" = "1" ]; then
    opt_log "skip opencode install (--skip-opencode)"; return 0
  fi
  if ! opt_is_termux_re; then
    opt_warn "setup oc termux re is for Termux re (com.termux.re) only - PREFIX=${PREFIX:-unset}"
    opt_warn "on standard Termux use the 'setup oc' menu item instead (dpkg path works there)"
    return 1
  fi
  check_disk
  ensure_dirs
  for d in curl dpkg-deb sha256sum awk; do
    if ! command -v "$d" >/dev/null 2>&1; then
      if [ "$d" = "curl" ] && command -v pkg >/dev/null 2>&1; then
        ui_spinner_run "pkg install curl" pkg install -y curl || return 1
      else
        opt_err "missing required command: $d"; return 1
      fi
    fi
  done

  cur="$(state_opencode_version)"

  # --- เลือกเวอร์ชัน: ไม่มี arg -> เมนูย่อย (engine เดียวกับเมนูหลัก) ----------
  if [ -z "$version_arg" ]; then
    MENU_ITEMS=(
      "v$OPTM_PINNED_OPENCODE_VERSION (pinned, v1)"
      "v$OPTM_OC_DEV_VERSION (dev)"
      "cancel"
    )
    MENU_STATUS=("$cur" "" "")
    MENU_TITLE="setup oc termux re"
    MENU_SUBTITLE="Termux re - pick opencode version (current: ${cur:-none})"
    menu_select || { opt_log "setup oc termux re cancelled - nothing changed"; return 0; }
    case "$MENU_RESULT" in
      0) version_arg="1" ;;
      1) version_arg="2" ;;
      *) opt_log "setup oc termux re cancelled - nothing changed"; return 0 ;;
    esac
  fi

  case "$version_arg" in
    1|v$OPTM_PINNED_OPENCODE_VERSION|$OPTM_PINNED_OPENCODE_VERSION)
      version="$OPTM_PINNED_OPENCODE_VERSION"; expect_sha="$OPTM_OC_119_SHA256" ;;
    2|v$OPTM_OC_DEV_VERSION|$OPTM_OC_DEV_VERSION)
      version="$OPTM_OC_DEV_VERSION"; expect_sha="$OPTM_OC_266_SHA256" ;;
    *)
      version="${version_arg#v}"; expect_sha="" ;;
  esac
  case "$version" in
    *[!A-Za-z0-9._-]*|'') opt_err "invalid version: $version_arg"; return 1 ;;
  esac
  tag="v$version"
  deb="opencode_${version}_aarch64.deb"
  url="$OPTM_OPENCODE_DEB_BASE/$tag/$deb"
  opt_log "installing opencode $tag on Termux re (current: ${cur:-none})"
  opt_log "source: $url"

  tmp="$(mktemp -d)" || { opt_err "mktemp failed"; return 1; }

  # --- SHA256 ที่คาดหวัง: ค่ารู้จักใช้ค่าฝังใน state.sh, อื่น ๆ เอาจาก SHA256SUMS -
  if [ -z "$expect_sha" ]; then
    ui_spinner_run "download SHA256SUMS ($tag)" \
      curl -fsSL -o "$tmp/SHA256SUMS" "$OPTM_OPENCODE_DEB_BASE/$tag/SHA256SUMS" \
      || { opt_err "cannot download SHA256SUMS for $tag (tag exists in $OPTM_OPENCODE_REPO_SLUG?)"; rm -rf "$tmp"; return 1; }
    expect_sha="$(awk -v f="$deb" '$2 == f {print $1; exit}' "$tmp/SHA256SUMS")"
    [ -n "$expect_sha" ] || { opt_err "$deb not in SHA256SUMS of $tag"; rm -rf "$tmp"; return 1; }
  fi

  # --- หา .deb ใน cache ก่อน, ไม่มี/ไม่ตรงค่อยโหลดจาก repo ---------------------
  cache_dir="${OPTM_ROOT:-$HOME/.local/share/Op-tM}/cache"
  mkdir -p "$cache_dir"
  deb_path=''
  for d in "${OPTM_OC_DEB_DIR:-}" "$cache_dir"; do
    [ -n "$d" ] || continue
    if [ -f "$d/$deb" ] && [ "$(_oc_re_sha256 "$d/$deb")" = "$expect_sha" ]; then
      deb_path="$d/$deb"; source_desc="local deb: $deb_path"; break
    fi
  done
  if [ -z "$deb_path" ]; then
    ui_spinner_run "download $deb" curl -fL --retry 3 -o "$tmp/$deb" "$url" \
      || { opt_err "download failed: $url"; rm -rf "$tmp"; return 1; }
    sums="$(_oc_re_sha256 "$tmp/$deb")"
    if [ "$sums" != "$expect_sha" ]; then
      opt_err "SHA256 mismatch for $deb (got $sums) - abort, nothing installed"; rm -rf "$tmp"; return 1
    fi
    deb_path="$tmp/$deb"; source_desc="$url"
    cp "$deb_path" "$cache_dir/$deb" 2>/dev/null || opt_warn "cached deb copy failed (non-fatal): $cache_dir/$deb"
  fi
  opt_log "deb source: $source_desc"

  # --- แตก .deb + ทดสอบ binary ก่อนแตะตัวปัจจุบัน ------------------------------
  dpkg-deb -x "$deb_path" "$tmp/root" || { opt_err "dpkg-deb -x failed: $deb_path"; rm -rf "$tmp"; return 1; }
  bin_src=''
  for d in \
    "$tmp/root/data/data/com.termux/files/usr/bin/opencode" \
    "$tmp/root/data/data/com.termux.re/files/usr/bin/opencode"; do
    if [ -f "$d" ]; then bin_src="$d"; break; fi
  done
  if [ -z "$bin_src" ]; then
    bin_src="$(find "$tmp/root" -type f -name opencode | head -n 1)"
  fi
  [ -n "$bin_src" ] && [ -f "$bin_src" ] || { opt_err "opencode binary not found inside $deb"; rm -rf "$tmp"; return 1; }

  pre_ver="$("$bin_src" --version 2>&1 | head -n 1 || true)"
  case "$pre_ver" in
    *"$version"*) opt_log "binary pre-check OK: $pre_ver" ;;
    *) opt_err "extracted binary does not run / wrong version ('$pre_ver', want $version) - abort before touching current install"; rm -rf "$tmp"; return 1 ;;
  esac

  # --- backup config (ถ้ายังไม่ backup ในรอบนี้) + backup binary เดิม ------------
  backup_before_write
  mkdir -p "$PREFIX/bin" "$PREFIX/lib/opencode"
  backup=''
  if [ -e "$PREFIX/bin/opencode" ]; then
    backup="$PREFIX/lib/opencode/opencode.bak.$(date +%Y%m%d-%H%M%S).$$"
    cp "$PREFIX/bin/opencode" "$backup" || { opt_err "backup of current binary failed - abort"; rm -rf "$tmp"; return 1; }
    opt_log "binary backup: $backup"
  fi

  # --- ติดตั้งแบบ atomic ---------------------------------------------------------
  new_bin="$PREFIX/bin/.opencode.new.$$"
  cp "$bin_src" "$new_bin" && chmod 755 "$new_bin" && mv -f "$new_bin" "$PREFIX/bin/opencode" \
    || { opt_err "install copy failed"; rm -f "$new_bin"; rm -rf "$tmp"; return 1; }
  hash -r 2>/dev/null || true

  new_ver="$("$PREFIX/bin/opencode" --version 2>&1 | head -n 1 || true)"
  case "$new_ver" in
    *"$version"*) : ;;
    *)
      opt_warn "post-install check failed ('$new_ver', want $version) - rolling back"
      if [ -n "$backup" ] && [ -f "$backup" ]; then
        cp "$backup" "$new_bin" && chmod 755 "$new_bin" && mv -f "$new_bin" "$PREFIX/bin/opencode" && hash -r 2>/dev/null || true
        opt_log "rolled back to: $("$PREFIX/bin/opencode" --version 2>&1 | head -n 1 || true)"
      fi
      rm -rf "$tmp"; return 1 ;;
  esac

  # --- TUI native lib มี RPATH เป็น prefix เดิมของ Termux ปกติ -------------------
  if ! grep -q "com.termux.re/files/usr/lib" "$HOME/.bashrc" 2>/dev/null; then
    touch "$HOME/.bashrc"
    cat >> "$HOME/.bashrc" <<'EOF'

# OpenCode TUI on Termux re: bundled native lib has RPATH to com.termux (old prefix)
case ":$LD_LIBRARY_PATH:" in
  *":/data/data/com.termux.re/files/usr/lib:"*) ;;
  *) export LD_LIBRARY_PATH="/data/data/com.termux.re/files/usr/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ;;
esac
EOF
    opt_log "added LD_LIBRARY_PATH workaround to ~/.bashrc (open a new shell to apply)"
  fi

  opt_log "opencode $new_ver installed on Termux re (source: $source_desc)"
  [ -n "$backup" ] && opt_log "previous binary backup: $backup"
  rm -rf "$tmp"
  return 0
}