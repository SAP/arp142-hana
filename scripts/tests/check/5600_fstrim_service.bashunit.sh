#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

timer_enabled_rc=1

systemctl() {
    case "$*" in
        'is-enabled fstrim.timer --quiet') return "${timer_enabled_rc}" ;;
        *)                                 return 1 ;;
    esac
}

# Columns: systemctl is-enabled RC, expected RC, label
function provider_fstrim_timer() {
    bashunit::data_set 1 0 'disabled timer'
    bashunit::data_set 0 2 'enabled timer'
}

# @data_provider provider_fstrim_timer
function test_fstrim_timer() {
    #arrange
    timer_enabled_rc=$1
    local -r expected_rc=$2
    local -r label=$3

    #act
    local rc=0
    check_5600_fstrim_service || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5600_test_loaded:-}" ]] && return 0
    _5600_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/5600_fstrim_service.check
    source "${PROGRAM_DIR}/../../lib/check/5600_fstrim_service.check"
}

function set_up() {
    timer_enabled_rc=1
}
