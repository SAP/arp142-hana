#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
if_aan=()

# Mock functions
LIB_FUNC_IS_CLOUD_MICROSOFT() { return 0; }

grep() {
    case "$*" in
        *'uevent') [[ ${#if_aan[@]} -eq 0 ]] && : || printf "%s\n" "${if_aan[@]}" ;;
        *) command grep "$@" ;;
    esac
}

# Columns: interface driver entries, expected RC, label
function provider_aan_interfaces_azure() {
    bashunit::data_set '' '' '' '' '' '' '' '' 2 'no interfaces'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth1/device/uevent:DRIVER=mana' '' '' '' '' '' '' 1 'one AAN and one synthetic interface'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=mana' '' '' '' '' '' '' '' 2 'single AAN without a pair'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth1/device/uevent:DRIVER=mana' '/sys/class/net/eth2/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth3/device/uevent:DRIVER=mlx' '' '' '' '' 0 'two AAN and two synthetic interfaces'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth1/device/uevent:DRIVER=mana' '/sys/class/net/eth2/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth3/device/uevent:DRIVER=mlx' '/sys/class/net/eth4/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth5/device/uevent:DRIVER=mlx' '/sys/class/net/eth6/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth7/device/uevent:DRIVER=mana' 0 'four AAN and four synthetic interfaces'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth1/device/uevent:DRIVER=hv_netvsc' '' '' '' '' '' '' 2 'only synthetic interfaces'
    bashunit::data_set '/sys/class/net/eth0/device/uevent:DRIVER=hv_netvsc' '/sys/class/net/eth1/device/uevent:DRIVER=mana' '/sys/class/net/eth2/device/uevent:DRIVER=hv_netvsc' '' '' '' '' '' 2 'partially enabled AAN'
    bashunit::data_set '' '' '' '' '' '' '' '' 3 'not Azure'
}

# @data_provider provider_aan_interfaces_azure
function test_aan_interfaces_azure() {

    #arrange
    if_aan=()
    for interface in "$1" "$2" "$3" "$4" "$5" "$6" "$7" "$8"; do
        [[ -n "${interface}" ]] && if_aan+=("${interface}")
    done
    local -r expected_rc=$9
    local -r label=${10}
    [[ "${label}" == 'not Azure' ]] && bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT 1

    #act
    local rc=0
    check_3301_aan_interfaces_azure || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3301_test_loaded:-}" ]] && return 0
    _3301_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3301_aan_interfaces_azure.check
    source "${PROGRAM_DIR}/../../lib/check/3301_aan_interfaces_azure.check"
}

function set_up() {
    if_aan=()
}
