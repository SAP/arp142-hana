#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
OS_VERSION='9.4'
TEST_SELINUX_MODE='Disabled'

# Mock functions
LIB_FUNC_IS_RHEL() { return 0 ; }
LIB_FUNC_IS_SLES() { return 1 ; }

# Mock LIB_FUNC_STRINGCONTAIN - checks if first arg contains second arg
LIB_FUNC_STRINGCONTAIN() {
    [[ "$1" == *"$2"* ]]
}

function provider_rhel_selinux() {
    bashunit::data_set '9.4'  'Disabled'   0 'RHEL9 disabled'
    bashunit::data_set '7.9'  'Disabled'   0 'RHEL7 disabled'
    bashunit::data_set '8.8'  'Disabled'   0 'RHEL8 disabled'
    bashunit::data_set '9.4'  'Permissive' 2 'RHEL9 permissive'
    bashunit::data_set '10.0' 'Permissive' 0 'RHEL10 permissive'
    bashunit::data_set '10.0' 'Disabled'   0 'RHEL10 disabled'
    bashunit::data_set '10.0' 'Enforcing'  2 'RHEL10 enforcing'
    bashunit::data_set '9.4'  'Enforcing'  2 'RHEL9 enforcing'
}

# @data_provider provider_rhel_selinux
function test_rhel_selinux_mode() {

    #arrange
    OS_VERSION=$1
    TEST_SELINUX_MODE=$2
    local -r expected_rc=$3
    local -r label=$4

    #act
    local rc=0
    check_0500_selinux || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function provider_sles_selinux() {
    bashunit::data_set '12.5' 'Disabled'   3 'SLES12'
    bashunit::data_set '15.6' 'Permissive' 3 'SLES15'
    bashunit::data_set '16.0' 'Permissive' 0 'SLES16 permissive'
    bashunit::data_set '16.0' 'Disabled'   0 'SLES16 disabled'
    bashunit::data_set '16.0' 'Enforcing'  2 'SLES16 enforcing'
    bashunit::data_set '11.4' 'Disabled'   1 'unsupported SLES release'
}

# @data_provider provider_sles_selinux
function test_sles_selinux_mode() {

    #arrange
    bashunit::mock LIB_FUNC_IS_RHEL 1
    bashunit::mock LIB_FUNC_IS_SLES 0
    OS_VERSION=$1
    TEST_SELINUX_MODE=$2
    local -r expected_rc=$3
    local -r label=$4

    #act
    local rc=0
    check_0500_selinux || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_non_rhel_non_sles_skipped() {

    #arrange
    bashunit::mock LIB_FUNC_IS_RHEL 1

    #act
    local rc=0
    check_0500_selinux || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-RHEL/non-SLES'
    assert_exit_code 3 'Expected RC=3 (skipped) for non-RHEL/non-SLES' "${rc}"
}

function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0500_test_loaded:-}" ]] && return 0
    _0500_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0500_selinux.check
    source "${PROGRAM_DIR}/../../lib/check/0500_selinux.check"

}

function set_up() {

    # Reset mock variables
    OS_VERSION='9.4'
    TEST_SELINUX_MODE='Disabled'

}
