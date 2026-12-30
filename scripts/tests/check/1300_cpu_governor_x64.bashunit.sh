#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

TEST_govs=()

function test_precondition_non_intel_skipped() {
    bashunit::mock LIB_FUNC_IS_INTEL 1
    TEST_govs=('performance')

    local rc=0
    check_1300_cpu_governor_x64 || rc=$?
    assert_check_processed "${rc}" 'non-Intel'
    assert_exit_code 3 'Expected RC=3 (skipped) on non-Intel systems' "${rc}"
}

function test_precondition_virtualized_skipped() {
    bashunit::mock LIB_FUNC_IS_BARE_METAL 1
    TEST_govs=('performance')

    local rc=0
    check_1300_cpu_governor_x64 || rc=$?
    assert_check_processed "${rc}" 'virtualized'
    assert_exit_code 3 'Expected RC=3 (skipped) on virtualized systems' "${rc}"
}

function provider_governor_x64() {
    bashunit::data_set ''             ''          1 'no governors'
    bashunit::data_set 'performance'  ''          0 'single performance governor'
    bashunit::data_set 'powersave'    ''          1 'single powersave governor'
    bashunit::data_set 'schedutil'    ''          1 'single schedutil governor'
    bashunit::data_set 'performance'  'powersave' 1 'multiple governors'
}

# Columns: first governor, second governor, expected RC, label
# @data_provider provider_governor_x64
function test_governor_x64_modes() {
    local -r first_governor=$1
    local -r second_governor=$2
    local -r expected_rc=$3
    local -r label=$4

    if [[ -n ${first_governor} ]]; then
        TEST_govs=("${first_governor}")
        if [[ -n ${second_governor} ]]; then
            TEST_govs+=("${second_governor}")
        fi
    else
        TEST_govs=()
    fi

    local rc=0
    check_1300_cpu_governor_x64 || rc=$?
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE
    [[ -n "${_1300_test_loaded:-}" ]] && return 0
    _1300_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1300_cpu_governor_x64.check
    source "${PROGRAM_DIR}/../../lib/check/1300_cpu_governor_x64.check"
}

function set_up() {
    TEST_govs=()
    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_BARE_METAL 0
}
