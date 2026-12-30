#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
OS_LEVEL=''

function test_kernel_azure_not_supported() {

    #arrange
    OS_LEVEL='4.12.14-122.103-azure'

    #act
    local rc=0
    check_0013_os_kernel_sles_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'Azure kernel'
    assert_exit_code 2 'Expected RC=2 (error) for Azure kernel' "${rc}"
}

function test_kernel_default_supported() {

    #arrange
    OS_LEVEL='4.12.14-122.103-default'

    #act
    local rc=0
    check_0013_os_kernel_sles_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'default kernel'
    assert_exit_code 0 'Expected RC=0 (ok) for default kernel' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0013_test_loaded:-}" ]] && return 0
    _0013_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0013_os_kernel_sles_azure.check
    source "${PROGRAM_DIR}/../../lib/check/0013_os_kernel_sles_azure.check"

}

function set_up() {

    # Reset mock variables
    OS_LEVEL=

    bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT 0
    bashunit::mock LIB_FUNC_IS_SLES 0

}
