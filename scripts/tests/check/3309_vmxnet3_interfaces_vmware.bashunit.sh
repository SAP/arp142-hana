#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
if_vmxnet3_3309=()

grep() {
    #we fake (grep DRIVER=vmxnet3 -rsH /sys/class/net/**/device/uevent)
    case "$*" in
        *'uevent') [[ ${#if_vmxnet3_3309[@]} -eq 0 ]] && : || printf "%s\n" "${if_vmxnet3_3309[@]}" ;;
        *) command grep "$@" ;;
    esac
}

# Columns: interface count, expected RC, label
function provider_vmxnet3_interface_count() {
    bashunit::data_set 0 2 '0 interfaces'
    bashunit::data_set 1 1 '1 interface'
    bashunit::data_set 2 0 '2 interfaces'
    bashunit::data_set 4 0 '4 interfaces'
}

# @data_provider provider_vmxnet3_interface_count
function test_vmxnet3_interface_count() {
    #arrange
    local count=$1
    local -r expected_rc=$2
    local -r label=$3
    if_vmxnet3_3309=()
    local index
    for ((index = 0; index < count; index++)); do
        if_vmxnet3_3309+=("/sys/class/net/eth${index}/device/uevent:DRIVER=vmxnet3")
    done
    bashunit::mock LIB_FUNC_IS_VIRT_VMWARE 0

    #act
    local rc=0
    check_3309_vmxnet3_interfaces_vmware || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3309_test_loaded:-}" ]] && return 0
    _3309_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3309_vmxnet3_interfaces_vmware.check
    source "${PROGRAM_DIR}/../../lib/check/3309_vmxnet3_interfaces_vmware.check"
}

function set_up() {
    if_vmxnet3_3309=()
}
