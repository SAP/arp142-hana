#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

TEST_ETHTOOL_OUTPUT=''
TEST_INTERFACES=()

function set_up_before_script() {

    set +eE

    [[ -n "${_3412_test_loaded:-}" ]] && return 0
    _3412_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3412_network_ringbuffer_azure.check
    source "${PROGRAM_DIR}/../../lib/check/3412_network_ringbuffer_azure.check"
}

function set_up() {
    bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT 0

    TEST_ETHTOOL_OUTPUT='Ring parameters for eth0:
Pre-set maximums:
RX: 4096
TX: 4096
Current hardware settings:
RX: 4096
TX: 4096'
    TEST_INTERFACES=(
        '/sys/class/net/eth0/device/uevent:DRIVER=hv_netvsc'
        '/sys/class/net/eth1/device/uevent:DRIVER=mana'
    )
    bashunit::mock grep <<< "$(printf '%s\n' "${TEST_INTERFACES[@]}")"
    bashunit::mock ethtool <<< "${TEST_ETHTOOL_OUTPUT}"
}

# Columns: driver, RX, TX, expected RC, label
function provider_ringbuffer_recommendations() {
    bashunit::data_set 'hv_netvsc' 1024 1024 0 'hv_netvsc at recommendation'
    bashunit::data_set 'mana' 1024 1024 1 'mana below recommendation'
    bashunit::data_set 'mlx5_core' 1024 1024 1 'mlx5_core below recommendation'
}

# @data_provider provider_ringbuffer_recommendations
function test_driver_ringbuffer_recommendation() {

    #arrange
    TEST_INTERFACES=("/sys/class/net/eth0/device/uevent:DRIVER=$1")
    TEST_ETHTOOL_OUTPUT=$(printf 'Ring parameters for eth0:\nPre-set maximums:\nRX: 4096\nTX: 4096\nCurrent hardware settings:\nRX: %s\nTX: %s' "$2" "$3")
    bashunit::mock grep <<< "$(printf '%s\n' "${TEST_INTERFACES[@]}")"
    bashunit::mock ethtool <<< "${TEST_ETHTOOL_OUTPUT}"
    local -r expected_rc=$4
    local -r label=$5

    #act
    local rc=0
    check_3412_network_ringbuffer_azure || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_all_ok() {

    #act
    local rc=0
    check_3412_network_ringbuffer_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'all ring buffers recommended'
    assert_exit_code 0 'Expected all ring buffers to pass' "${rc}"
}

function test_ring_buffer_too_small_warning() {

    #arrange
    TEST_ETHTOOL_OUTPUT='Ring parameters for eth0:
Pre-set maximums:
RX: 4096
TX: 4096
Current hardware settings:
RX: 256
TX: 256'
    bashunit::mock ethtool <<< "${TEST_ETHTOOL_OUTPUT}"

    #act
    local rc=0
    check_3412_network_ringbuffer_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'small ring buffers'
    assert_exit_code 1 'Expected warning for small ring buffers' "${rc}"
}

function test_ring_buffer_larger_ok() {

    #arrange
    TEST_ETHTOOL_OUTPUT='Ring parameters for eth0:
Pre-set maximums:
RX: 4096
TX: 4096
Current hardware settings:
RX: 4096
TX: 4096'
    bashunit::mock ethtool <<< "${TEST_ETHTOOL_OUTPUT}"

    #act
    local rc=0
    check_3412_network_ringbuffer_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'ring buffers above recommendation'
    assert_exit_code 0 'Expected recommended ring buffers to pass' "${rc}"
}

function test_not_azure_skip() {

    #arrange
    bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT 1

    #act
    local rc=0
    check_3412_network_ringbuffer_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'not Azure'
    assert_exit_code 3 'Expected check to skip outside Azure' "${rc}"
}

function test_no_interfaces_warning() {

    #arrange
    TEST_INTERFACES=()
    bashunit::mock grep 1

    #act
    local rc=0
    check_3412_network_ringbuffer_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'no interfaces'
    assert_exit_code 1 'Expected warning when there are no interfaces' "${rc}"
}

function test_partial_ring_buffer_warning() {

    #arrange
    TEST_INTERFACES=(
        '/sys/class/net/eth0/device/uevent:DRIVER=hv_netvsc'
        '/sys/class/net/eth1/device/uevent:DRIVER=mana'
        '/sys/class/net/eth2/device/uevent:DRIVER=hv_netvsc'
    )
    TEST_ETHTOOL_OUTPUT='Ring parameters for eth0:
Pre-set maximums:
RX: 4096
TX: 4096
Current hardware settings:
RX: 256
TX: 1024'
    bashunit::mock grep <<< "$(printf '%s\n' "${TEST_INTERFACES[@]}")"
    bashunit::mock ethtool <<< "${TEST_ETHTOOL_OUTPUT}"

    #act
    local rc=0
    check_3412_network_ringbuffer_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'partial ring buffer issue'
    assert_exit_code 1 'Expected warning for partial ring buffer issue' "${rc}"
}
