#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "${PROGRAM_DIR}" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

TEST_intel_pstate_status='active'
TEST_intel_pstate_no_turbo=0
TEST_intel_pstate_max_perf_pct=100

function test_non_intel_skipped() {
    bashunit::mock LIB_FUNC_IS_INTEL 1

    local rc=0
    check_1610_cpu_intelpstates_intel || rc=$?

    assert_check_processed "${rc}" "non-Intel environment"
    assert_exit_code 3 'Expected RC=3 (skipped) on non-Intel systems' "${rc}"
}

function test_virtualized_skipped() {
    bashunit::mock LIB_FUNC_IS_BARE_METAL 1

    local rc=0
    check_1610_cpu_intelpstates_intel || rc=$?

    assert_check_processed "${rc}" "virtualized environment"
    assert_exit_code 3 'Expected RC=3 (skipped) on virtualized systems' "${rc}"
}

# Columns: driver status, no_turbo, max_perf_pct, expected RC, label
function provider_intel_pstate_parameters() {
    bashunit::data_set 'passive' 0 100 3 'inactive intel_pstate driver'
    bashunit::data_set 'active'  0 100 0 'recommended intel_pstate parameters'
    bashunit::data_set 'active'  1 100 1 'no_turbo enabled'
    bashunit::data_set 'active'  0 90  1 'reduced maximum performance'
}

# @data_provider provider_intel_pstate_parameters
function test_intel_pstate_parameters() {
    TEST_intel_pstate_status=$1
    TEST_intel_pstate_no_turbo=$2
    TEST_intel_pstate_max_perf_pct=$3
    local -r expected_rc=$4 label=$5

    local rc=0
    check_1610_cpu_intelpstates_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_1610_test_loaded:-}" ]] && return 0
    _1610_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1610_cpu_intelpstates_intel.check
    source "${PROGRAM_DIR}/../../lib/check/1610_cpu_intelpstates_intel.check"
}

function set_up() {
    TEST_intel_pstate_status='active'
    TEST_intel_pstate_no_turbo=0
    TEST_intel_pstate_max_perf_pct=100

    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_BARE_METAL 0
}
