#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
OS_VERSION=''
OS_LEVEL=''

# Mock functions
LIB_FUNC_IS_SLES() { return 0 ; }
LIB_FUNC_IS_CLOUD_MICROSOFT() { return 1 ; }
LIB_FUNC_IS_CLOUD_GOOGLE() { return 1 ; }
LIB_FUNC_IS_IBMPOWER() { return 1 ; }
LIB_FUNC_IS_VIRT_VMWARE() { return 1 ; }
LIB_FUNC_NORMALIZE_KERNELn() { : ; }
LIB_FUNC_COMPARE_VERSIONS() { return 0 ; }

function test_sles_kernel_with_issue() {

    #arrange
    OS_VERSION='12.5'
    OS_LEVEL='4.12.14-122.1'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 0  # kernel equals upper boundary (not higher)

    #act
    local rc=0
    check_0011_os_kernel_knownissue_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'kernel with known issue'
    assert_exit_code 2 'Expected RC=2 (error) for kernel with known issue' "${rc}"
}

function test_sles_kernel_no_issue() {

    #arrange
    OS_VERSION='12.5'
    OS_LEVEL='4.12.14-122.8'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 1  # kernel higher than upper boundary

    #act
    local rc=0
    check_0011_os_kernel_knownissue_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'kernel without issue'
    assert_exit_code 0 'Expected RC=0 (ok) for kernel without issue' "${rc}"
}

function test_sles_not_applicable() {

    #arrange
    bashunit::mock LIB_FUNC_IS_SLES 1  # not SLES
    OS_VERSION='11.3'
    OS_LEVEL='3.0.0'

    #act
    local rc=0
    check_0011_os_kernel_knownissue_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-SLES'
    assert_exit_code 3 'Expected RC=3 (skipped) for non-SLES' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0011_test_loaded:-}" ]] && return 0
    _0011_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0011_os_kernel_knownissue_sles.check
    source "${PROGRAM_DIR}/../../lib/check/0011_os_kernel_knownissue_sles.check"

}

function set_up() {

    # Reset mock variables
    OS_VERSION=
    OS_LEVEL=

}
