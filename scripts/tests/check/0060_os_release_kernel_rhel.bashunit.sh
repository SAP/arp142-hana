#!/usr/bin/env bash
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

OS_VERSION=''
OS_LEVEL=''
LIB_FUNC_NORMALIZE_KERNEL_RETURN=''
COMPARE_VERSIONS_RC=0
COMPARE_VERSIONS_ARGUMENTS=()

LIB_FUNC_IS_RHEL() { return 0; }
LIB_FUNC_NORMALIZE_KERNEL() {
    LIB_FUNC_NORMALIZE_KERNEL_RETURN="${1%%.el*}"
}
LIB_FUNC_COMPARE_VERSIONS() {
    COMPARE_VERSIONS_ARGUMENTS=("$1" "$2")
    return "${COMPARE_VERSIONS_RC}"
}

assert_check_processed() {
    local rc=$1
    local context="${2:-}"
    assert_not_equals 99 "${rc}" "Check must be processed${context:+ in }${context}"
}

function test_rhel98_kernel_matches_release() {
    #arrange
    OS_VERSION='9.8'
    OS_LEVEL='5.14.0-687.64.1.el9_8.x86_64'

    #act
    local rc=0
    check_0060_os_release_kernel_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 9.8 kernel release'
    assert_exit_code 0 'RHEL 9.8 kernel should match its release' "${rc}"
    assert_equals '5.14.0-687' "${COMPARE_VERSIONS_ARGUMENTS[1]}"
}

function set_up_before_script() {
    set +eE
    [[ -n "${_0060_test_loaded:-}" ]] && return 0
    _0060_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../../lib/check/0060_os_release_kernel_rhel.check
    source "${PROGRAM_DIR}/../../lib/check/0060_os_release_kernel_rhel.check"
}

function set_up() {
    OS_VERSION=''
    OS_LEVEL=''
    LIB_FUNC_NORMALIZE_KERNEL_RETURN=''
    COMPARE_VERSIONS_RC=0
    COMPARE_VERSIONS_ARGUMENTS=()
}
