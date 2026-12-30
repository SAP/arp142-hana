#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
if_gvnic_3304=()

grep() {
    #we fake (grep DRIVER=gve -rsH /sys/class/net/**/device/uevent)
    case "$*" in
        *'DRIVER=gve'*'uevent') [[ ${#if_gvnic_3304[@]} -eq 0 ]] && : || printf "%s\n" "${if_gvnic_3304[@]}" ;;
        *) command grep "$@" ;;
    esac
}

# Columns: interface count, expected RC, label
function provider_gvnic_interface_count() {
    bashunit::data_set 0 2 '0 gvnic interfaces'
    bashunit::data_set 1 1 '1 gvnic interface'
    bashunit::data_set 2 0 '2 gvnic interfaces'
    bashunit::data_set 4 0 '4 gvnic interfaces'
}

# @data_provider provider_gvnic_interface_count
function test_gvnic_interface_count() {
    #arrange
    local count=$1
    local -r expected_rc=$2
    local -r label=$3
    if_gvnic_3304=()
    local index
    for ((index = 0; index < count; index++)); do
        if_gvnic_3304+=("/sys/class/net/eth${index}/device/uevent:DRIVER=gve")
    done
    bashunit::mock LIB_FUNC_IS_CLOUD_GOOGLE 0
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 0

    #act
    local rc=0
    check_3304_gvnic_interfaces_gcp || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_not_gcp_skip() {
    #arrange
    bashunit::mock LIB_FUNC_IS_CLOUD_GOOGLE 3

    #act
    local rc=0
    check_3304_gvnic_interfaces_gcp || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-GCP'
    assert_exit_code 3 'Expected RC=3 for non-GCP' "${rc}"
}

function test_not_kvm_skip() {
    #arrange
    bashunit::mock LIB_FUNC_IS_CLOUD_GOOGLE 0
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 3

    #act
    local rc=0
    check_3304_gvnic_interfaces_gcp || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-KVM'
    assert_exit_code 3 'Expected RC=3 for non-KVM' "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3304_test_loaded:-}" ]] && return 0
    _3304_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3304_gvnic_interfaces_gcp.check
    source "${PROGRAM_DIR}/../../lib/check/3304_gvnic_interfaces_gcp.check"
}

function set_up() {
    if_gvnic_3304=()
}
