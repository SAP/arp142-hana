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
LIB_FUNC_NORMALIZE_KERNEL_RETURN=''

# Mock functions
LIB_FUNC_IS_INTEL() { return 0 ; }
LIB_FUNC_IS_RHEL() { return 0 ; }
LIB_FUNC_NORMALIZE_KERNEL() {
    LIB_FUNC_NORMALIZE_KERNEL_RETURN="${1%%.el*}"
}
LIB_FUNC_COMPARE_VERSIONS() { return 0 ; }

function test_rhel_not_supported() {

    #arrange
    OS_VERSION='6.9'

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'unsupported RHEL'
    assert_exit_code 2 'Expected RC=2 (error) for unsupported RHEL' "${rc}"
}

function test_rhel_supported_kernel_tolow() {

    #arrange
    OS_VERSION='8.10'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'kernel too low'
    assert_exit_code 2 'Expected RC=2 (error) for kernel too low' "${rc}"
}

function test_rhel_supported_kernel_ok() {

    #arrange
    OS_VERSION='8.10'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 1

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'supported kernel'
    assert_exit_code 0 'Expected RC=0 (ok) for supported kernel' "${rc}"
}

function test_rhel10_supported_kernel_ok() {

    #arrange
    OS_VERSION='10.0'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 1

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 10.0 supported kernel'
    assert_exit_code 0 'Expected RC=0 (ok) for RHEL 10.0 supported kernel' "${rc}"
}

function test_rhel10_supported_kernel_tolow() {
    #arrange
    OS_VERSION='10.0'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 10.0 kernel too low'
    assert_exit_code 2 'Expected RC=2 (error) for RHEL 10.0 kernel too low' "${rc}"
}

function test_rhel102_supported_kernel_ok() {

    #arrange
    OS_VERSION='10.2'
    OS_LEVEL='6.12.0-211.70.1.el10_2.x86_64'
    bashunit::spy LIB_FUNC_COMPARE_VERSIONS
    bashunit::mock_sequence LIB_FUNC_COMPARE_VERSIONS 1

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 10.2 supported kernel'
    assert_exit_code 0 'Expected RC=0 (ok) for RHEL 10.2 supported kernel' "${rc}"
    assert_have_been_called_with LIB_FUNC_COMPARE_VERSIONS '6.12.0-211.70.1 6.12.0-211.63.1'
}

function test_rhel102_supported_kernel_tolow() {

    #arrange
    OS_VERSION='10.2'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 10.2 kernel too low'
    assert_exit_code 2 'Expected RC=2 (error) for RHEL 10.2 kernel too low' "${rc}"
}

function test_rhel98_minimum_kernel() {
    #arrange
    OS_VERSION='9.8'
    OS_LEVEL='5.14.0-700.1.1.el9_8.x86_64'
    bashunit::spy LIB_FUNC_COMPARE_VERSIONS
    bashunit::mock_sequence LIB_FUNC_COMPARE_VERSIONS 0

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 9.8 minimum kernel'
    assert_exit_code 0 'Expected RC=0 for RHEL 9.8 minimum kernel' "${rc}"
    assert_have_been_called_with LIB_FUNC_COMPARE_VERSIONS '5.14.0-700.1.1 5.14.0-687.64.1'
}

function test_rhel98_kernel_below_minimum() {
    #arrange
    OS_VERSION='9.8'
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2

    #act
    check_0020_os_kernel_rhel
    local rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 9.8 kernel below minimum'
    assert_exit_code 2 'Expected RC=2 for RHEL 9.8 kernel below minimum' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0020_test_loaded:-}" ]] && return 0
    _0020_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0020_os_kernel_rhel.check
    source "${PROGRAM_DIR}/../../lib/check/0020_os_kernel_rhel.check"

}

function set_up() {

    # Reset mock variables
    OS_VERSION=
    OS_LEVEL=
    LIB_FUNC_NORMALIZE_KERNEL_RETURN=

}
