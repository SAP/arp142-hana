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
LIB_FUNC_IS_INTEL() { return 0 ; }
LIB_FUNC_IS_SLES() { return 0 ; }
LIB_FUNC_NORMALIZE_KERNELn() { : ; }
LIB_FUNC_COMPARE_VERSIONS() { return 0 ; }

function test_sles_not_supported() {

    #arrange
    OS_VERSION='11.3'

    #act
    local rc=0
    check_0010_os_kernel_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'unsupported SLES'
    assert_exit_code 2 'Expected RC=2 (error) for unsupported SLES' "${rc}"
}

function test_sles_supported_kernel_tolow() {

    #arrange
    OS_VERSION='15.7'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2

    #act
    local rc=0
    check_0010_os_kernel_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'kernel too low'
    assert_exit_code 2 'Expected RC=2 (error) for kernel too low' "${rc}"
}

function test_sles_supported_kernel_ok() {

    #arrange
    OS_VERSION='15.7'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 1

    #act
    local rc=0
    check_0010_os_kernel_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'supported kernel'
    assert_exit_code 0 'Expected RC=0 (ok) for supported kernel' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0010_test_loaded:-}" ]] && return 0
    _0010_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0010_os_kernel_sles.check
    source "${PROGRAM_DIR}/../../lib/check/0010_os_kernel_sles.check"

}

function set_up() {

    # Reset mock variables
    OS_VERSION=
    OS_LEVEL=

}
