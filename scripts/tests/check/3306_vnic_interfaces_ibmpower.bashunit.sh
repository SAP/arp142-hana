#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
if_vnic_3306=()

grep() {
    #we fake (grep DRIVER=ibmvnic -rsH /sys/class/net/**/device/uevent)
    case "$*" in
        *'DRIVER=ibmvnic'*'uevent') [[ ${#if_vnic_3306[@]} -eq 0 ]] && : || printf "%s\n" "${if_vnic_3306[@]}" ;;
        *) command grep "$@" ;;
    esac
}

# Columns: interface count, expected RC, label
function provider_vnic_interface_count() {
    bashunit::data_set 0 2 '0 vnic interfaces'
    bashunit::data_set 1 1 '1 vnic interface'
    bashunit::data_set 2 0 '2 vnic interfaces'
    bashunit::data_set 4 0 '4 vnic interfaces'
}

# @data_provider provider_vnic_interface_count
function test_vnic_interface_count() {
    #arrange
    local count=$1
    local -r expected_rc=$2
    local -r label=$3
    if_vnic_3306=()
    local index
    for ((index = 0; index < count; index++)); do
        if_vnic_3306+=("/sys/class/net/eth${index}/device/uevent:DRIVER=ibmvnic")
    done
    bashunit::mock LIB_FUNC_IS_IBMPOWER 0

    #act
    local rc=0
    check_3306_vnic_interfaces_ibmpower || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_not_ibmpower_skip() {
    #arrange
    bashunit::mock LIB_FUNC_IS_IBMPOWER 3

    #act
    local rc=0
    check_3306_vnic_interfaces_ibmpower || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-IBM Power'
    assert_exit_code 3 'Expected RC=3 for non-IBM Power' "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3306_test_loaded:-}" ]] && return 0
    _3306_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3306_vnic_interfaces_ibmpower.check
    source "${PROGRAM_DIR}/../../lib/check/3306_vnic_interfaces_ibmpower.check"
}

function set_up() {
    if_vnic_3306=()
}
