#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# shellcheck disable=SC2034
HANA_SIDS=()
# shellcheck disable=SC2034
OS_VERSION=''

LIB_FUNC_STRINGCONTAIN() { [[ "$1" == *"$2"* ]] ; }
LIB_FUNC_COMPARE_VERSIONS() {
    [[ "$1" == "$2" ]] && return 0
    return 2
}

function test_rhel102_sps7_minimum_supported() {
    # shellcheck disable=SC2034
    OS_VERSION='10.2'
    # shellcheck disable=SC2034
    HANA_SIDS=('HDB')
    bashunit::mock GET_HANA_ARRAY_KV <<< '2.00.079.11'

    local rc=0
    check_0007_os_hana_release_rhel || rc=$?
    assert_check_processed "${rc}" 'RHEL 10.2 HANA SPS 07 minimum'
    assert_exit_code 0 'RHEL 10.2 should support HANA 2.00.079.11' "${rc}"
}

function test_rhel102_sps8_minimum_supported() {
    # shellcheck disable=SC2034
    OS_VERSION='10.2'
    # shellcheck disable=SC2034
    HANA_SIDS=('HDB')
    bashunit::mock GET_HANA_ARRAY_KV <<< '2.00.089.05'

    local rc=0
    check_0007_os_hana_release_rhel || rc=$?
    assert_check_processed "${rc}" 'RHEL 10.2 HANA SPS 08 minimum'
    assert_exit_code 0 'RHEL 10.2 should support HANA 2.00.089.05' "${rc}"
}

function test_rhel98_sps7_minimum_supported() {
    # shellcheck disable=SC2034
    OS_VERSION='9.8'
    # shellcheck disable=SC2034
    HANA_SIDS=('HDB')
    bashunit::mock GET_HANA_ARRAY_KV <<< '2.00.079.11'

    local rc=0
    check_0007_os_hana_release_rhel || rc=$?
    assert_check_processed "${rc}" 'RHEL 9.8 HANA SPS 07 minimum'
    assert_exit_code 0 'RHEL 9.8 should support HANA 2.00.079.11' "${rc}"
}

function test_rhel98_sps8_minimum_supported() {
    # shellcheck disable=SC2034
    OS_VERSION='9.8'
    # shellcheck disable=SC2034
    HANA_SIDS=('HDB')
    bashunit::mock GET_HANA_ARRAY_KV <<< '2.00.089.05'

    local rc=0
    check_0007_os_hana_release_rhel || rc=$?
    assert_check_processed "${rc}" 'RHEL 9.8 HANA SPS 08 minimum'
    assert_exit_code 0 'RHEL 9.8 should support HANA 2.00.089.05' "${rc}"
}

function set_up_before_script() {
    set +eE
    [[ -n "${_0007_test_loaded:-}" ]] && return 0
    _0007_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0007_os_hana_release_rhel.check
    source "${PROGRAM_DIR}/../../lib/check/0007_os_hana_release_rhel.check"
}

function set_up() {
    bashunit::mock LIB_FUNC_IS_RHEL 0
}