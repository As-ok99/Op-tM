#!/usr/bin/env bash
# install.sh - Op-tM entrypoint.
#   curl -fsSL https://raw.githubusercontent.com/As-ok99/Op-tM/main/install.sh | bash
#   (public repo: no token needed; if ever made private again, add a token header - see README)
# Detects the environment, installs/clones the repo to ~/.local/share/Op-tM,
# then opens the interactive menu. Idempotent: re-running updates in place.
set -uo pipefail

REPO_SLUG="As-ok99/Op-tM"
DEST="${OPTM_DEST:-$HOME/.local/share/Op-tM}"
SKIP_PKG="${OPTM_SKIP_PKG:-0}"; SKIP_OC="${OPTM_SKIP_OPENCODE:-0}"
for a in "$@"; do
  case "$a" in
    --skip-pkg) SKIP_PKG=1 ;;
    --skip-opencode) SKIP_OC=1 ;;
    -h|--help) printf 'Usage: install.sh [--skip-pkg] [--skip-opencode]\n'; exit 0 ;;
    *) printf '[install] unknown option: %s\n' "$a" >&2; exit 2 ;;
  esac
done
export OPTM_SKIP_PKG="$SKIP_PKG" OPTM_SKIP_OPENCODE="$SKIP_OC"

log() { printf '[install] %s\n' "$*"; }
warn() { printf '[install] WARN: %s\n' "$*" >&2; }
die() { printf '[install] ERROR: %s\n' "$*" >&2; exit 1; }

# --- environment checks -------------------------------------------------------
case "${PREFIX:-}" in
  */com.termux.re/files/usr) log "environment: Termux re (com.termux.re) detected" ;;
  */com.termux/files/usr) log "environment: Termux official detected" ;;
  *) case "${TERMUX_APP__PACKAGE_NAME:-}" in
       com.termux.re) log "environment: Termux re (com.termux.re) detected" ;;
       com.termux) log "environment: Termux official detected" ;;
       *) warn "environment not recognized as Termux (PREFIX=${PREFIX:-unset}) - continuing anyway (sandbox/Linux ok); Termux-re installer stays disabled" ;;
     esac ;;
esac
log "disk: $(df -h "$HOME" 2>/dev/null | awk 'NR==2{print $4" free"}')"
avail_kb="$(df -k "$HOME" 2>/dev/null | awk 'NR==2{print $4}')"
[ -n "${avail_kb:-}" ] && [ "$avail_kb" -lt 2097152 ] 2>/dev/null && warn "less than ~2 GiB free - curl (23) risk; free space first"
missing=""
for c in git curl python3; do command -v "$c" >/dev/null 2>&1 || missing="$missing $c"; done
if [ -n "$missing" ]; then
  if [ "$SKIP_PKG" != "1" ] && command -v pkg >/dev/null 2>&1; then
    log "installing missing tools:$missing"
    # shellcheck disable=SC2086
    pkg install -y $missing || die "pkg install failed"
  else
    die "missing required tools:$missing (install them, or re-run without --skip-pkg on Termux)"
  fi
fi
command -v python3 >/dev/null 2>&1 || die "python3 still missing"

# --- obtain the repo ----------------------------------------------------------
src_dir=""
_bsrc="${BASH_SOURCE[0]:-}"
case "$_bsrc" in
  /*|./*|../*|*/*) _d="$(dirname "$_bsrc")" ; [ -f "$_d/core/menu.sh" ] && src_dir="$_d" ;;
esac

if [ -n "$src_dir" ]; then
  log "installing from local checkout: $src_dir"
  mkdir -p "$(dirname "$DEST")"
  if [ "$src_dir" != "$DEST" ]; then
    rm -rf "$DEST"; mkdir -p "$DEST"
    ( cd "$src_dir" && tar cf - --exclude=.git . ) | ( cd "$DEST" && tar xf - ) || die "copy failed"
  fi
elif [ -d "$DEST/.git" ]; then
  log "updating existing checkout in $DEST"
  git -C "$DEST" pull --ff-only || die "git pull failed (local changes in $DEST?)"
elif command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  log "cloning $REPO_SLUG with gh -> $DEST"
  gh repo clone "$REPO_SLUG" "$DEST" -- --depth 1 || die "gh repo clone failed"
elif command -v git >/dev/null 2>&1; then
  log "cloning $REPO_SLUG with git -> $DEST"
  git clone --depth 1 "https://github.com/$REPO_SLUG.git" "$DEST" || die "git clone failed (private repo? use gh auth / token tarball)"
else
  die "no git/gh available to clone $REPO_SLUG"
fi

[ -f "$DEST/op-tm" ] || die "install incomplete: $DEST/op-tm missing"
chmod +x "$DEST/op-tm" "$DEST/install.sh" 2>/dev/null || true
mkdir -p "$HOME/bin" 2>/dev/null || true
ln -sf "$DEST/op-tm" "$HOME/bin/op-tm" 2>/dev/null || warn "could not symlink ~/bin/op-tm (non-fatal)"
# A fresh Termux PATH contains $PREFIX/bin but not ~/bin, so a ~/bin-only
# symlink leaves `op-tm` unfindable in new shells. Prefer $PREFIX/bin (on
# PATH by default in both Termux flavours); fall back to teaching .bashrc.
if [ -n "${PREFIX:-}" ] && mkdir -p "$PREFIX/bin" 2>/dev/null && ln -sf "$DEST/op-tm" "$PREFIX/bin/op-tm" 2>/dev/null; then
  log "op-tm on PATH: $PREFIX/bin/op-tm"
elif ! grep -q 'op-tm CLI lives in ~/bin' "$HOME/.bashrc" 2>/dev/null; then
  touch "$HOME/.bashrc" 2>/dev/null || true
  cat >> "$HOME/.bashrc" <<'EOF'

# op-tm CLI lives in ~/bin (symlink created by install.sh) - keep it on PATH
case ":$PATH:" in
  *":$HOME/bin:"*) ;;
  *) export PATH="$HOME/bin:$PATH" ;;
esac
EOF
  log "added ~/bin to PATH in ~/.bashrc (open a new shell, then run: op-tm)"
else
  log "op-tm ready at ~/bin/op-tm (PATH already covers it)"
fi

log "installed to $DEST"
missing_final=""
for c in git curl python3; do command -v "$c" >/dev/null 2>&1 || missing_final="$missing_final $c"; done
if [ -n "$missing_final" ]; then
  warn "still missing:$missing_final - open a new shell and run 'op-tm doctor'"
else
  log "preflight OK: git/curl/python3 present - type 'op-tm' anytime to reopen this menu"
fi
if [ "${OPTM_NO_MENU:-0}" = "1" ]; then
  log "OPTM_NO_MENU=1 - run 'op-tm' to open the menu"
  exit 0
fi
menu_args=()
[ "$SKIP_PKG" = "1" ] && menu_args+=(--skip-pkg)
[ "$SKIP_OC" = "1" ] && menu_args+=(--skip-opencode)
if [ -t 0 ] || (exec 3</dev/tty) 2>/dev/null; then
  log "opening menu (arrows/jk · Enter · q to quit)"
  exec bash "$DEST/op-tm" "${menu_args[@]}"
fi
log "no terminal attached - open Termux and run: op-tm"
# shellcheck disable=SC2086
log "  (or directly: $DEST/op-tm ${menu_args[*]})"
