#!/usr/bin/env bash

tt_rename_pane_path="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/tt-rename-pane"

function set_up() {
  tt_rename_pane_tmpdir="$(mktemp -d)"
  tt_rename_pane_fake_bin="$tt_rename_pane_tmpdir/bin"
  tt_rename_pane_log="$tt_rename_pane_tmpdir/tmux.log"
  mkdir -p "$tt_rename_pane_fake_bin"

  # A fake tmux that logs every call. The caller is in session "main", window
  # 2. Any target containing "missing" fails the way tmux does.
  # shellcheck disable=SC2016
  printf '%s\n' \
    '#!/bin/sh' \
    'printf "%s\n" "$*" >>"$TT_RENAME_PANE_LOG"' \
    'case "$*" in *missing*) echo "can'"'"'t find it" >&2; exit 1 ;; esac' \
    'case "$1" in' \
    '  display-message)' \
    '    case "$5" in' \
    '      "#{session_name}:#{window_index}") echo main:2 ;;' \
    '      "#{pane_id}") echo %target ;;' \
    '    esac' \
    '    ;;' \
    'esac' >"$tt_rename_pane_fake_bin/tmux"
  chmod +x "$tt_rename_pane_fake_bin/tmux"
}

function tear_down() {
  rm -rf "$tt_rename_pane_tmpdir"
}

function run_tt_rename_pane() {
  TMUX_PANE=%caller TT_RENAME_PANE_LOG="$tt_rename_pane_log" \
    PATH="$tt_rename_pane_fake_bin:$PATH" "$tt_rename_pane_path" "$@"
}

# Prints the pane target tt-rename-pane looked up.
function resolved_target() {
  : >"$tt_rename_pane_log"
  run_tt_rename_pane "$@" >/dev/null 2>&1
  awk '$1 == "list-panes" { print $3 }' "$tt_rename_pane_log"
}

function test_locks_title_then_sets_joined_name() {
  run_tt_rename_pane -t 1 api server

  assert_same $'set-option -p -t %target allow-set-title off\nselect-pane -t %target -T api server' \
    "$(tail -n 2 "$tt_rename_pane_log")"
}

function test_resolves_short_targets_against_the_callers_window() {
  assert_same main:2.1 "$(resolved_target -t 1 x)"
  assert_same main:3.2 "$(resolved_target -t 3.2 x)"
  assert_same work:4.1 "$(resolved_target -t work:4.1 x)"
  assert_same %7 "$(resolved_target -t %7 x)"
}

function test_renames_the_callers_pane_without_t() {
  assert_same %caller "$(resolved_target api)"
  assert_same %caller "$(resolved_target 1 api)"
}

function test_renames_nothing_when_pane_is_missing() {
  run_tt_rename_pane -t missing x 2>/dev/null
  local status=$?

  assert_same 1 "$status"
  assert_not_contains "select-pane" "$(cat "$tt_rename_pane_log")"
}

function test_rejects_missing_name() {
  run_tt_rename_pane >/dev/null 2>&1
  assert_same 2 "$?"

  run_tt_rename_pane -t 1 >/dev/null 2>&1
  assert_same 2 "$?"
}
