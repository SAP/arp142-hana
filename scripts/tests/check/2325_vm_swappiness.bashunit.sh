#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

TEST_VM_SWAPPINESS=''

# Columns: RHEL check result, SLES check result, swappiness, expected RC, label
function provider_swappiness() {
    bashunit::data_set 1 0 60 0 'SLES swappiness=60'
    bashunit::data_set 1 0 10 2 'SLES swappiness=10'
    bashunit::data_set 0 1 10 0 'RHEL swappiness=10'
    bashunit::data_set 0 1 60 2 'RHEL swappiness=60'
    bashunit::data_set 1 0 0 2 'SLES swappiness=0'
    bashunit::data_set 0 1 0 2 'RHEL swappiness=0'
    bashunit::data_set 1 0 1 2 'SLES swappiness=1'
    bashunit::data_set 0 1 9 2 'RHEL swappiness=9'
}

function set_up_before_script() {
    set +eE

    [[ -n "${_2325_test_loaded:-}" ]] && return 0
    _2325_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2325_vm_swappiness.check
    source "${PROGRAM_DIR}/../../lib/check/2325_vm_swappiness.check"
}

function set_up() {
    TEST_VM_SWAPPINESS=''
}

# @data_provider provider_swappiness
function test_swappiness_value() {
    bashunit::mock LIB_FUNC_IS_RHEL "$1"
    bashunit::mock LIB_FUNC_IS_SLES "$2"
    TEST_VM_SWAPPINESS=$3
    local -r expected_rc=$4 label=$5

    local rc=0
    check_2325_vm_swappiness || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_swappiness_file_not_readable() {
    bashunit::mock check_2325_vm_swappiness 3

    local rc=0
    check_2325_vm_swappiness || rc=$?

    assert_check_processed "${rc}" 'swappiness file not readable'
    assert_exit_code 3 'Expected RC=3 (skipped) when file not readable' "${rc}"
}
