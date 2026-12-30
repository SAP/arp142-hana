#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
OS_VERSION=''
OS_NAME=''
TEST_INTEL_IDLE='intel_idle'
TEST_driverMaxCstate=0
TEST_maxCstateLatency=0

# Columns: OS version, driver max_cstate, C-state latency, force latency, expected RC, label
function provider_cstate_latency() {
    bashunit::data_set '12.5' 6 33         2000000000 2 'C-state latency too high'
    bashunit::data_set '12.5' 6 2000000000 70         2 'force latency too high'
    bashunit::data_set '12.5' 6 10         2000000000 0 'C-state latency 10'
    bashunit::data_set '12.5' 6 2000000000 3          0 'force latency 3'
    bashunit::data_set '12.5' 1 3          2000000000 0 'low C-state latency'
    bashunit::data_set '12.5' 6 1          2000000000 1 'latency exactly 1'
    bashunit::data_set '12.5' 6 2          2000000000 1 'latency exactly C1'
    bashunit::data_set '15.4' 6 5          2000000000 0 'SLES 15'
    bashunit::data_set '12.5' 0 1          2000000000 1 'driver max_cstate 0'
    bashunit::data_set '12.5' 6 0          2000000000 2 'latency zero'
    bashunit::data_set '12.5' 6 15         8          0 'force latency limiting C-state'
}

# @data_provider provider_cstate_latency
function test_cstate_latency() {
    OS_VERSION=$1
    TEST_driverMaxCstate=$2
    TEST_maxCstateLatency=$3
    bashunit::mock hexdump <<< "$4"
    local -r expected_rc=$5 label=$6

    local rc=0
    check_1410_cpu_idle_intel_cstates_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_non_root_warning() {
    bashunit::mock LIB_FUNC_IS_ROOT 1
    OS_VERSION='12.5'
    TEST_driverMaxCstate=6
    TEST_maxCstateLatency=5
    bashunit::mock hexdump <<< '2000000000'

    local rc=0
    check_1410_cpu_idle_intel_cstates_intel || rc=$?

    assert_check_processed "${rc}" 'non-root'
    assert_exit_code 0 'Expected RC=0 (ok) for non-root' "${rc}"
}

function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_1410_test_loaded:-}" ]] && return 0
    _1410_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1410_cpu_idle_intel_cstates_intel.check
    source "${PROGRAM_DIR}/../../lib/check/1410_cpu_idle_intel_cstates_intel.check"

}

function set_up() {

    # Reset mock variables
    OS_VERSION=
    OS_NAME=
    TEST_driverMaxCstate=0
    TEST_maxCstateLatency=0

    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_SLES 0
    bashunit::mock LIB_FUNC_IS_RHEL 1
    bashunit::mock LIB_FUNC_IS_ROOT 0

}
