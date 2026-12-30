#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "${PROGRAM_DIR}" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

TEST_scaling_driver=''
TEST_hwp_enabled=false

function test_non_intel_skipped() {
    bashunit::mock LIB_FUNC_IS_INTEL 1

    local rc=0
    check_1600_cpu_pstates_intel || rc=$?

    assert_check_processed "${rc}" "non-Intel environment"
    assert_exit_code 3 'Expected RC=3 (skipped) on non-Intel systems' "${rc}"
}

function test_virtualized_skipped() {
    bashunit::mock LIB_FUNC_IS_BARE_METAL 1

    local rc=0
    check_1600_cpu_pstates_intel || rc=$?

    assert_check_processed "${rc}" "virtualized environment"
    assert_exit_code 3 'Expected RC=3 (skipped) on virtualized systems' "${rc}"
}

# Columns: scaling driver, expected RC, label
function provider_scaling_driver() {
    bashunit::data_set 'intel_pstate'  0 'active intel_pstate without HWP'
    bashunit::data_set 'intel_cpufreq' 1 'passive intel_pstate'
    bashunit::data_set ''              1 'missing driver'
    bashunit::data_set 'acpi-cpufreq'  1 'other driver'
}

# @data_provider provider_scaling_driver
function test_scaling_driver() {
    TEST_scaling_driver=$1
    local -r expected_rc=$2 label=$3

    local rc=0
    check_1600_cpu_pstates_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_1600_test_loaded:-}" ]] && return 0
    _1600_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1600_cpu_pstates_intel.check
    source "${PROGRAM_DIR}/../../lib/check/1600_cpu_pstates_intel.check"
}

function set_up() {
    TEST_scaling_driver=''
    TEST_hwp_enabled=false

    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_BARE_METAL 0
}
