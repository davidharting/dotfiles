#!/usr/bin/env bash

tt_path="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/tt"

function set_up() {
  tt_tmpdir="$(mktemp -d)"
  tt_tmpdir="$(cd "$tt_tmpdir" && pwd -P)"
  tt_fake_bin="$tt_tmpdir/bin"
  mkdir -p "$tt_fake_bin"

  # Fake tmux: has-session succeeds only when TT_TEST_EXISTING=1; every other
  # call is logged as one line of space-joined arguments.
  # shellcheck disable=SC2016
  printf '%s\n' \
    '#!/bin/sh' \
    'if [ "$1" = has-session ]; then' \
    '  [ "${TT_TEST_EXISTING:-0}" = 1 ]' \
    '  exit' \
    'fi' \
    'echo "$*"' >"$tt_fake_bin/tmux"
  chmod +x "$tt_fake_bin/tmux"
}

function tear_down() {
  rm -rf "$tt_tmpdir"
}

function run_tt_outside_tmux() {
  env -u TMUX HOME="$tt_tmpdir" PATH="$tt_fake_bin:$PATH" "$tt_path" "$@"
}

function run_tt_inside_tmux() {
  TMUX=/tmp/tmux-test,1,0 HOME="$tt_tmpdir" PATH="$tt_fake_bin:$PATH" "$tt_path" "$@"
}

function test_creates_task_dir_and_session_then_attaches() {
  assert_same \
    "new-session -d -s GROW-1234 Rotate certs -c $tt_tmpdir/tt/tasks/grow-1234-rotate-certs
attach-session -t =GROW-1234 Rotate certs" \
    "$(run_tt_outside_tmux GROW-1234 Rotate certs)"
  assert_directory_exists "$tt_tmpdir/tt/tasks/grow-1234-rotate-certs"
}

function test_switches_to_existing_session_without_recreating_it() {
  assert_same \
    "switch-client -t =GROW-1234 Rotate certs" \
    "$(TT_TEST_EXISTING=1 run_tt_inside_tmux "GROW-1234 Rotate certs")"
}

function test_replaces_target_separators_in_session_name() {
  assert_same \
    "new-session -d -s Fix- deploy v1-2 -c $tt_tmpdir/tt/tasks/fix-deploy-v1-2
switch-client -t =Fix- deploy v1-2" \
    "$(run_tt_inside_tmux "Fix: deploy v1.2")"
}

function test_help_prints_usage_without_creating_a_session() {
  local output
  output="$(run_tt_outside_tmux --help)"
  assert_same 0 "$?"
  assert_contains "Usage: tt TASK NAME..." "$output"
  assert_not_contains "new-session" "$output"
}

function test_requires_a_task_name() {
  run_tt_outside_tmux 2>/dev/null
  assert_same 2 "$?"
}
