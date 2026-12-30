#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
OS_VERSION='12.5'                   #doesn't matter
LIB_FUNC_NORMALIZE_RPM_RETURN=''    #doesn't matter
declare -i compare_version_rc=0
declare -i rpm_rc=0

# Mock functions
LIB_FUNC_IS_INTEL() { return 0 ; }
LIB_FUNC_IS_RHEL() { return 1 ; }
LIB_FUNC_IS_SLES() { return 0 ; }
LIB_FUNC_NORMALIZE_RPM() { : ; }

LIB_FUNC_COMPARE_VERSIONS() {
    # shellcheck disable=SC2086
    return $compare_version_rc ;
}

rpm() {
    return "${rpm_rc}"
}


# Columns: rpm RC, compare versions RC, expected RC, label
function provider_gpfs_version() {
    bashunit::data_set 1 0 3 'GPFS not installed'
    bashunit::data_set 0 2 2 'GPFS version too low'
    bashunit::data_set 0 1 0 'GPFS version ok'
}

# @data_provider provider_gpfs_version
function test_gpfs_version() {

    #arrange
    rpm_rc=$1
    compare_version_rc=$2
    local -r expected_rc=$3
    local -r label=$4

    #act
    local rc=0
    check_4500_ibm-gpfs_version_intel || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_4500_test_loaded:-}" ]] && return 0
    _4500_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/4500_ibm-gpfs_version_intel.check
    source "${PROGRAM_DIR}/../../lib/check/4500_ibm-gpfs_version_intel.check"

}

function set_up() {

    # Reset mock variables
    rpm_rc=0
    compare_version_rc=0

}
