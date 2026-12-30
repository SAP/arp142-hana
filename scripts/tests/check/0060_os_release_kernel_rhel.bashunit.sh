#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

OS_VERSION=''
OS_LEVEL=''
LIB_FUNC_NORMALIZE_KERNEL_RETURN=''

LIB_FUNC_IS_RHEL() { return 0; }
LIB_FUNC_NORMALIZE_KERNEL() {
    LIB_FUNC_NORMALIZE_KERNEL_RETURN="${1%%.el*}"
}
LIB_FUNC_COMPARE_VERSIONS() { return 0; }

function test_rhel98_kernel_matches_release() {
    #arrange
    OS_VERSION='9.8'
    OS_LEVEL='5.14.0-687.64.1.el9_8.x86_64'
    bashunit::spy LIB_FUNC_COMPARE_VERSIONS

    #act
    local rc=0
    check_0060_os_release_kernel_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 9.8 kernel release'
    assert_exit_code 0 'RHEL 9.8 kernel should match its release' "${rc}"
    assert_have_been_called_with LIB_FUNC_COMPARE_VERSIONS '5.14.0-687 5.14.0-687'
}

function set_up_before_script() {
    set +eE
    [[ -n "${_0060_test_loaded:-}" ]] && return 0
    _0060_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0060_os_release_kernel_rhel.check
    source "${PROGRAM_DIR}/../../lib/check/0060_os_release_kernel_rhel.check"
}

function set_up() {
    OS_VERSION=''
    OS_LEVEL=''
    LIB_FUNC_NORMALIZE_KERNEL_RETURN=''
}
