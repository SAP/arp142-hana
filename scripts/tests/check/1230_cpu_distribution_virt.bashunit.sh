#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Columns: CPU node data, expected RC, label
function provider_cpu_distribution() {
    bashunit::data_set '/sys/devices/system/node/node6/cpulist:0-39' 0 '1 NUMA with node'
    bashunit::data_set $'/sys/devices/system/node/node0/cpulist:\n/sys/devices/system/node/node6/cpulist:0-39' 0 '2 NUMA with empty node0'
    bashunit::data_set $'/sys/devices/system/node/node0/cpulist:40-79\n/sys/devices/system/node/node6/cpulist:0-39' 0 '2 NUMA with same CPU count'
    bashunit::data_set $'/sys/devices/system/node/node0/cpulist:40-59,60-79\n/sys/devices/system/node/node6/cpulist:0-39' 0 '2 NUMA with multiple CPU ranges'
    bashunit::data_set $'/sys/devices/system/node/node0/cpulist:0-7,16-23,32-39,48-55\n/sys/devices/system/node/node6/cpulist:0-31' 0 'complicated CPU ranges'
    bashunit::data_set $'/sys/devices/system/node/node0/cpulist:0-39\n/sys/devices/system/node/node2/cpulist:\n/sys/devices/system/node/node4/cpulist:0-39\n/sys/devices/system/node/node6/cpulist:' 0 'ignoring nodes with no CPUs'
    bashunit::data_set $'/sys/devices/system/node/node0/cpulist:0-15\n/sys/devices/system/node/node6/cpulist:0-7' 2 'imbalanced CPUs'
    bashunit::data_set $'/sys/devices/system/node/node0/cpulist:0-21\n/sys/devices/system/node/node4/cpulist:0-49\n/sys/devices/system/node/node6/cpulist:0-49' 2 'NUMA0 below margin'
    bashunit::data_set $'/sys/devices/system/node/node0/cpulist:0-29\n/sys/devices/system/node/node4/cpulist:0-19\n/sys/devices/system/node/node6/cpulist:0-19' 2 'NUMA0 above margin'
}

# @data_provider provider_cpu_distribution
function test_cpu_distribution() {

    #arrange
    local -r expected_rc=$2 label=$3
    bashunit::mock grep <<< "$1"

    #act
    local rc=0
    check_1230_cpu_distribution_virt || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_1230_test_loaded:-}" ]] && return 0
    _1230_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1230_cpu_distribution_virt.check
    source "${PROGRAM_DIR}/../../lib/check/1230_cpu_distribution_virt.check"

}

function set_up() {
    bashunit::mock LIB_FUNC_IS_BARE_METAL 1
}
