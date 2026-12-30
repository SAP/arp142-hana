#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
if_mtu=()

# Mock functions
LIB_FUNC_IS_CLOUD_AMAZON() { return 0; }

grep() {
    case "$*" in
        *'mtu') printf "%s\n" "${if_mtu[@]}" ;;
        *) command grep "$@" ;;
    esac
}

# Columns: interface MTU entries, expected RC, label
function provider_mtu_jumbo_amazon() {
    bashunit::data_set '/sys/class/net/eth0/mtu:1500' '' '' '' 0 'one standard-MTU interface'
    bashunit::data_set '/sys/class/net/eth0/mtu:1500' '/sys/class/net/lo/mtu:65536' '' '' 0 'loopback ignored'
    bashunit::data_set '/sys/class/net/eth0/mtu:1500' '/sys/class/net/eth1/mtu:8999' '/sys/class/net/eth1/mtu:9000' '/sys/class/net/lo/mtu:65536' 1 'MTU below recommendation'
    bashunit::data_set '/sys/class/net/eth0/mtu:1500' '/sys/class/net/eth1/mtu:9002' '/sys/class/net/lo/mtu:65536' '' 2 'MTU above recommendation'
    bashunit::data_set '/sys/class/net/eth0/mtu:1500' '/sys/class/net/eth1/mtu:9001' '/sys/class/net/eth2/mtu:9001' '/sys/class/net/lo/mtu:65536' 0 'recommended MTU on multiple interfaces'
    bashunit::data_set '/sys/class/net//mtu:9000' '/sys/class/net/eth1/mtu:' '' '' 1 'malformed interface output'
}

# @data_provider provider_mtu_jumbo_amazon
function test_mtu_jumbo_amazon() {

    #arrange
    if_mtu=()
    for interface in "$1" "$2" "$3" "$4"; do
        [[ -n "${interface}" ]] && if_mtu+=("${interface}")
    done
    local -r expected_rc=$5
    local -r label=$6

    #act
    local rc=0
    check_3202_mtu_jumbo_amazon || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {

    set +eE

    [[ -n "${_3202_test_loaded:-}" ]] && return 0
    _3202_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3202_mtu_jumbo_amazon.check
    source "${PROGRAM_DIR}/../../lib/check/3202_mtu_jumbo_amazon.check"
}

function set_up() {
    if_mtu=()
}
