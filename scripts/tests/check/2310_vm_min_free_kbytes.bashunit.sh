#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

OS_VERSION=''
LIB_PLATF_RAM_MiB_AVAILABLE=0
path_to_min_free_kbytes=''

# Columns: OS version, current value, available RAM, expected RC, label
function provider_mfkb_limits() {
    bashunit::data_set ''     0       262144  2 'below minimum'
    bashunit::data_set ''     2097153 262144  2 'above maximum'
    bashunit::data_set ''     128     131072  0 'minimum at 128 GiB'
    bashunit::data_set '12.5' 65536   265216  0 'old limit at 259 GiB'
    bashunit::data_set '12.5' 65000   265216  2 'old limit too low at 259 GiB'
    bashunit::data_set '12.5' 65536   4238336 0 'old limit at 4139 GiB'
    bashunit::data_set '15.6' 65536   265216  0 'new limit at 259 GiB'
    bashunit::data_set '15.6' 65000   265216  2 'new limit too low at 259 GiB'
    bashunit::data_set '15.6' 262144 4238336 0 'new limit at 4139 GiB'
    bashunit::data_set '15.6' 262100 4238336 2 'new limit too low at 4139 GiB'
}

# @data_provider provider_mfkb_limits
function test_mfkb_limits() {
    OS_VERSION=$1
    local -r current_value=$2
    LIB_PLATF_RAM_MiB_AVAILABLE=$3
    local -r expected_rc=$4 label=$5
    path_to_min_free_kbytes="${PROGRAM_DIR}/mock_min_free_kbytes"
    echo "${current_value}" > "${path_to_min_free_kbytes}"

    local rc=0
    check_2310_vm_min_free_kbytes || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_mfkb_not_configurable() {
    path_to_min_free_kbytes='tmp123456'

    local rc=0
    check_2310_vm_min_free_kbytes || rc=$?

    assert_check_processed "${rc}" 'not configurable'
    assert_exit_code 3 'Expected RC=3 for non-configurable parameter' "${rc}"
}

function test_mfkb_rhel_minimum_mem128G_ok() {
    bashunit::mock LIB_FUNC_IS_RHEL 0
    bashunit::mock LIB_FUNC_IS_SLES 1
    path_to_min_free_kbytes="${PROGRAM_DIR}/mock_min_free_kbytes"
    echo 128 > "${path_to_min_free_kbytes}"
    LIB_PLATF_RAM_MiB_AVAILABLE=131072

    local rc=0
    check_2310_vm_min_free_kbytes || rc=$?

    assert_check_processed "${rc}" 'RHEL'
    assert_exit_code 0 'Expected RC=0 for RHEL minimum at 128 GiB' "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_2310_test_loaded:-}" ]] && return 0
    _2310_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2310_vm_min_free_kbytes.check
    source "${PROGRAM_DIR}/../../lib/check/2310_vm_min_free_kbytes.check"
}

function set_up() {
    OS_VERSION=''
    LIB_PLATF_RAM_MiB_AVAILABLE=0
    path_to_min_free_kbytes=''
    bashunit::mock LIB_FUNC_IS_RHEL 1
    bashunit::mock LIB_FUNC_IS_SLES 0
    bashunit::mock grep 1
    echo 0 > "${PROGRAM_DIR}/mock_min_free_kbytes"
}

function tear_down() {
    rm -f "${PROGRAM_DIR}/mock_min_free_kbytes"
}
