#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
if_ena=()

# Mock functions
LIB_FUNC_IS_CLOUD_AMAZON() { return 0; }

grep() {
    case "$*" in
        *'uevent') [[ ${#if_ena[@]} -eq 0 ]] && : || printf "%s\n" "${if_ena[@]}" ;;
        *) command grep "$@" ;;
    esac
}

# Columns: interface entries, expected RC, label
function provider_ena_interfaces_amazon() {
    bashunit::data_set '' '' '' '' 2 'no interfaces'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=ena' '' '' '' 1 'one interface'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=ena' '/sys/class/net/eth1/device/uevent:DRIVER=ena' '' '' 0 'two interfaces'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=ena' '/sys/class/net/eth1/device/uevent:DRIVER=ena' '/sys/class/net/eth2/device/uevent:DRIVER=ena' '/sys/class/net/eth4/device/uevent:DRIVER=ena' 0 'four interfaces'
}

# @data_provider provider_ena_interfaces_amazon
function test_ena_interfaces_amazon() {

    #arrange
    if_ena=()
    for interface in "$1" "$2" "$3" "$4"; do
        [[ -n "${interface}" ]] && if_ena+=("${interface}")
    done
    local -r expected_rc=$5
    local -r label=$6

    #act
    local rc=0
    check_3302_ena_interfaces_amazon || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3302_test_loaded:-}" ]] && return 0
    _3302_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3302_ena_interfaces_amazon.check
    source "${PROGRAM_DIR}/../../lib/check/3302_ena_interfaces_amazon.check"
}

function set_up() {
    if_ena=()
}
