#!/usr/bin/env bash
# core/log.sh - logging helpers (sourced, not executed)

opt_log()  { printf '[Op-tM] %s\n' "$*"; }
opt_warn() { printf '[Op-tM] WARN: %s\n' "$*" >&2; }
opt_err()  { printf '[Op-tM] ERROR: %s\n' "$*" >&2; }
opt_die()  { opt_err "$*"; return 1; }
