#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

[[ -n "${_2230_test_loaded:-}" ]] && return 0
_2230_test_loaded=true

mem_nodes=()
cpu_nodes=()

grep() {
    case "$*" in
        *'meminfo')     printf '%s\n' "${mem_nodes[@]}" ;;
        *'cpulist')     printf '%s\n' "${cpu_nodes[@]}" ;;
        *)              command grep "$@" ;;
    esac
}

function provider_numa_distribution() {
    bashunit::data_set 'Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node6/cpulist:0-39' 0 '1 NUMA with node ok'
    bashunit::data_set 'Node 0 MemTotal:              0 kB|Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node0/cpulist:|/sys/devices/system/node/node6/cpulist:0-39' 0 '2 NUMA with numa0 empty ignored'
    bashunit::data_set 'Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node6/cpulist:0-39|/sys/devices/system/node/node0/cpulist:' 1 'NUMA different number'
    bashunit::data_set 'Node 0 MemTotal:               0 kB|Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node6/cpulist:0-39|/sys/devices/system/node/node0/cpulist:' 1 '2 NUMA with numa nodes not matching'
    bashunit::data_set 'Node 0 MemTotal:       502777024 kB|Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node0/cpulist:40-79|/sys/devices/system/node/node6/cpulist:0-39' 0 '2 NUMA with both nodes ok'
    bashunit::data_set 'Node 0 MemTotal:       502777024 kB|Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node0/cpulist:|/sys/devices/system/node/node6/cpulist:0-39' 1 '2 NUMA with numa0 memory but no CPU'
    bashunit::data_set 'Node 0 MemTotal:               0 kB|Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node0/cpulist:40-79|/sys/devices/system/node/node6/cpulist:0-39' 2 '2 NUMA with numa0 CPU but no memory'
    bashunit::data_set 'Node 0 MemTotal:       502777024 kB|Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node0/cpulist:40-59,60-79|/sys/devices/system/node/node6/cpulist:0-39' 0 '2 NUMA with numa0 multiple CPU ranges simple'
    bashunit::data_set 'Node 0 MemTotal:       502777024 kB|Node 6 MemTotal:       502777024 kB' '/sys/devices/system/node/node0/cpulist:0-7,16-23,32-39,48-55|/sys/devices/system/node/node6/cpulist:0-31' 0 '2 NUMA with numa0 multiple CPU ranges complicated'
    bashunit::data_set 'Node 0 MemTotal:       5500000 kB|Node 6 MemTotal:       8000000 kB' '/sys/devices/system/node/node0/cpulist:0-41|/sys/devices/system/node/node6/cpulist:0-49' 2 '2 NUMA with numa0 ratio lt margin'
    bashunit::data_set 'Node 0 MemTotal:       1250000 kB|Node 6 MemTotal:       2000000 kB' '/sys/devices/system/node/node0/cpulist:40-49|/sys/devices/system/node/node6/cpulist:0-19' 2 '2 NUMA with numa0 ratio gt margin'
    bashunit::data_set 'Node 0 MemTotal:       2000000 kB|Node 6 MemTotal:       2000000 kB' '/sys/devices/system/node/node0/cpulist:40-59|/sys/devices/system/node/node6/cpulist:0-39' 2 '2 NUMA with both ratio out margin'
}

# @data_provider provider_numa_distribution
function test_numa_distribution() {
    IFS='|' read -r -a mem_nodes <<< "$1"
    IFS='|' read -r -a cpu_nodes <<< "$2"
    local -r expected_rc=$3
    local -r label=$4

    local rc=0
    check_2230_numa_distribution || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2230_numa_distribution.check
    source "${PROGRAM_DIR}/../../lib/check/2230_numa_distribution.check"
}

function set_up() {
    mem_nodes=()
    cpu_nodes=()
    bashunit::mock LIB_FUNC_IS_BARE_METAL 1
}
