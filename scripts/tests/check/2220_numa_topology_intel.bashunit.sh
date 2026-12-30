#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

[[ -n "${_2220_test_loaded:-}" ]] && return 0
_2220_test_loaded=true

LIB_PLATF_CPU_SOCKETS=8
path_to_numa_distance=''

function provider_numa_topology() {
    bashunit::data_set 1 8 none '' 3 'not Intel CPU'
    bashunit::data_set 0 unset none '' 1 'sockets unknown'
    bashunit::data_set 0 4 none '' 3 'less than 8 sockets'
    bashunit::data_set 0 8 file '10 20 30 40 50 60 70 80' 0 'exactly 8 sockets'
    bashunit::data_set 0 12 file '10 20 30 40 50 60 70 80 90 10 20 30' 0 'more than 8 sockets'
    bashunit::data_set 0 8 missing '' 3 'NUMA distance file not found'
    bashunit::data_set 0 8 file '10 20 20 20 20 20 20 20' 2 'incorrect NUMA pattern exact match'
    bashunit::data_set 0 12 file '10 20 20 20 20 20 20 20 20 20 20 20' 2 'incorrect NUMA pattern 12 sockets'
    bashunit::data_set 0 8 file '10 20 30 20 30 20 30 20' 0 'correct NUMA topology different pattern'
    bashunit::data_set 0 8 file '10 21 22 23 24 25 26 27' 0 'correct NUMA topology different values'
    bashunit::data_set 0 8 directory '' 2 'NUMA file read error'
    bashunit::data_set 0 8 file '10 20 20 20 20 20 20 21' 0 'NUMA pattern single digit differences'
}

# @data_provider provider_numa_topology
function test_numa_topology() {
    local -r intel_rc=$1
    local -r sockets=$2
    local -r file_mode=$3
    local -r distance=$4
    local -r expected_rc=$5
    local -r label=$6

    bashunit::mock LIB_FUNC_IS_INTEL "${intel_rc}"
    if [[ "${sockets}" == unset ]]; then
        unset LIB_PLATF_CPU_SOCKETS
    else
        LIB_PLATF_CPU_SOCKETS=${sockets}
    fi

    case "${file_mode}" in
        file)
            printf '%s\n' "${distance}" > "${PROGRAM_DIR}/mock_numa_distance"
            path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance"
            ;;
        missing|none)
            path_to_numa_distance="${PROGRAM_DIR}/nonexistent_numa_distance"
            ;;
        directory)
            mkdir -p "${PROGRAM_DIR}/mock_numa_distance_dir"
            path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance_dir"
            ;;
    esac

    local rc=0
    check_2220_numa_topology_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2220_numa_topology_intel.check
    source "${PROGRAM_DIR}/../../lib/check/2220_numa_topology_intel.check"
}

function set_up() {
    bashunit::mock LIB_FUNC_IS_INTEL 1
    LIB_PLATF_CPU_SOCKETS=8
    path_to_numa_distance="/sys/devices/system/node/node0/distance"

    rm -f "${PROGRAM_DIR}/mock_numa_distance"
    rm -rf "${PROGRAM_DIR}/mock_numa_distance_dir"
}

function tear_down() {
    rm -f "${PROGRAM_DIR}/mock_numa_distance"
    rm -rf "${PROGRAM_DIR}/mock_numa_distance_dir"
}
