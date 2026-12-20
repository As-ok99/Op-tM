#!/usr/bin/env bash
# tests/env-pkg-test.sh - regression tests for environment-filtered menu
# items and repo-aware package selection. Runs anywhere (CI ubuntu or
# Termux): apt-cache is stubbed per house profile, no network/pkg needed.
# Exit 0 = all assertions passed.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAILS=0

note_ok() { printf 'ok   - %s\n' "$1"; }
note_fail() { printf 'FAIL - %s\n' "$1"; FAILS=1; }
has_token() { local t; for t in $1; do [ "$t" = "$2" ] && return 0; done; return 1; }
assert_in() { if has_token "$1" "$2"; then note_ok "$3"; else note_fail "$3 (missing token: $2)"; fi; }
assert_not_in() { if has_token "$1" "$2"; then note_fail "$3 (unexpected token: $2)"; else note_ok "$3"; fi; }

# --- stub apt-cache -----------------------------------------------------------
STUBDIR="$(mktemp -d)"
trap 'rm -rf "$STUBDIR"' EXIT
cat > "$STUBDIR/apt-cache" <<'STUB'
#!/usr/bin/env bash
# Stub of `apt-cache policy <pkg>` driven by $STUB_PROFILE.
[ "${1:-}" = "policy" ] || exit 0
pkg="${2:-}"
case "${STUB_PROFILE:-re}" in
  official)
    case "$pkg" in
      nodejs) echo "nodejs:"; echo "  Candidate: 22.0.0" ;;
      nodejs-lts) echo "nodejs-lts:"; echo "  Candidate: 22.0.0" ;;
      bun) echo "bun:"; echo "  Candidate: 1.2.0" ;;
      ast-grep) echo "ast-grep:"; echo "  Candidate: 0.30.0" ;;
      shellcheck) echo "shellcheck:"; echo "  Candidate: 0.10.0" ;;
      *) echo "$pkg:"; echo "  Candidate: 1.0" ;;
    esac ;;
  *) # termux-re profile: no nodejs/bun/ast-grep/shellcheck in repo
    case "$pkg" in
      nodejs) echo "nodejs:"; echo "  Candidate: (none)" ;;
      nodejs-lts) echo "nodejs-lts:"; echo "  Candidate: 24.22.3" ;;
      bun|ast-grep|shellcheck) : ;;
      *) echo "$pkg:"; echo "  Candidate: 1.0" ;;
    esac ;;
esac
STUB
chmod +x "$STUBDIR/apt-cache"
export PATH="$STUBDIR:$PATH"

# --- pkg selection ------------------------------------------------------------
# shellcheck disable=SC1091
source "$ROOT/core/log.sh"
# shellcheck disable=SC1091
source "$ROOT/core/ui.sh"
# shellcheck disable=SC1091
source "$ROOT/modules/setup_oc.sh"

echo "-- pkg selection: official profile"
STUB_PROFILE=official _setup_oc_pkg_list >/dev/null 2>&1
[ "$_SETUP_OC_NODE_PKG" = "nodejs" ] && note_ok "official: node_pkg=nodejs" || note_fail "official: node_pkg=$_SETUP_OC_NODE_PKG (want nodejs)"
for tok in nodejs bun npm ripgrep jq ast-grep shellcheck; do
  assert_in "$_SETUP_OC_PKGS" "$tok" "official: selects $tok"
done
assert_not_in "$_SETUP_OC_PKGS" "nodejs-lts" "official: does not select nodejs-lts"

echo "-- pkg selection: termux-re profile"
STUB_PROFILE=re _setup_oc_pkg_list >/dev/null 2>&1
[ "$_SETUP_OC_NODE_PKG" = "nodejs-lts" ] && note_ok "re: node_pkg=nodejs-lts" || note_fail "re: node_pkg=$_SETUP_OC_NODE_PKG (want nodejs-lts)"
for tok in nodejs-lts npm ripgrep jq; do
  assert_in "$_SETUP_OC_PKGS" "$tok" "re: selects $tok"
done
for tok in nodejs bun ast-grep shellcheck; do
  assert_not_in "$_SETUP_OC_PKGS" "$tok" "re: skips $tok"
done

# --- env-filtered menu items --------------------------------------------------
# shellcheck disable=SC1091
source "$ROOT/op-tm" >/dev/null 2>&1 || { echo "FAIL - cannot source op-tm"; exit 1; }
menu_items_for() { # <prefix> <app-package> -> item labels, one per line
  ( PREFIX="$1" TERMUX_APP__PACKAGE_NAME="$2" build_menu >/dev/null 2>&1; printf '%s\n' "${MENU_ITEMS[@]}" )
}
has_line() { printf '%s\n' "$1" | grep -qxF "$2"; }
assert_line() { if has_line "$1" "$2"; then note_ok "$3"; else note_fail "$3 (missing item: $2)"; fi; }
assert_no_line() { if has_line "$1" "$2"; then note_fail "$3 (unexpected item: $2)"; else note_ok "$3"; fi; }

re_items="$(menu_items_for /data/data/com.termux.re/files/usr com.termux.re)"
off_items="$(menu_items_for /data/data/com.termux/files/usr com.termux)"
oth_items="$(menu_items_for /usr "")"

assert_line "$re_items" "setup oc termux re" "menu(re): offers setup oc termux re"
assert_no_line "$re_items" "setup oc" "menu(re): no standalone setup oc"
assert_line "$off_items" "setup oc" "menu(official): offers setup oc"
assert_no_line "$off_items" "setup oc termux re" "menu(official): no setup oc termux re"
assert_line "$oth_items" "setup oc" "menu(other): offers setup oc"
assert_no_line "$oth_items" "setup oc termux re" "menu(other): no setup oc termux re"
for items in "$re_items" "$off_items" "$oth_items"; do
  for shared in "setup full" "fix ast-grep" "continue session" "list sessions" "doctor" "validate"; do
    assert_line "$items" "$shared" "menu: shared item present: $shared"
  done
done

if [ "$FAILS" = 1 ]; then echo "env-pkg-test: FAILED"; exit 1; fi
echo "env-pkg-test: PASS"
