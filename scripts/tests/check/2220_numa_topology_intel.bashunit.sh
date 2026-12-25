#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

[[ -n "${_2220_numa_topology_intel_test_loaded:-}" ]] && return 0
_2220_numa_topology_intel_test_loaded=true

# Mock variables
is_intel=1
LIB_PLATF_CPU_SOCKETS=8
path_to_numa_distance=''

assert_check_processed() {
    local rc=$1
    local context="${2:-}"
    assert_not_equals 99 "${rc}" "Check must be processed${context:+ in }${context}"
}

function test_not_intel_cpu() {

    #arrange
    is_intel=1
    LIB_PLATF_CPU_SOCKETS=8

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 3 '' "${rc}"
}

function test_sockets_unknown() {

    #arrange
    is_intel=0
    unset LIB_PLATF_CPU_SOCKETS

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 1 '' "${rc}"
}

function test_less_than_8_sockets() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=4

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 3 '' "${rc}"
}

function test_exactly_8_sockets() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=8
    echo "10 20 30 40 50 60 70 80" > "${PROGRAM_DIR}/mock_numa_distance"
    path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_more_than_8_sockets() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=12
    echo "10 20 30 40 50 60 70 80 90 10 20 30" > "${PROGRAM_DIR}/mock_numa_distance"
    path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_numa_distance_file_not_found() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=8
    path_to_numa_distance="${PROGRAM_DIR}/nonexistent_numa_distance"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 3 '' "${rc}"
}

function test_incorrect_numa_pattern_exact_match() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=8
    echo "10 20 20 20 20 20 20 20" > "${PROGRAM_DIR}/mock_numa_distance"
    path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_incorrect_numa_pattern_12sockets() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=12
    echo "10 20 20 20 20 20 20 20 20 20 20 20" > "${PROGRAM_DIR}/mock_numa_distance"
    path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_correct_numa_topology_different_pattern() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=8
    echo "10 20 30 20 30 20 30 20" > "${PROGRAM_DIR}/mock_numa_distance"
    path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_correct_numa_topology_different_values() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=8
    echo "10 21 22 23 24 25 26 27" > "${PROGRAM_DIR}/mock_numa_distance"
    path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_numa_file_read_error() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=8
    # Create a directory instead of a file to simulate read error
    mkdir -p "${PROGRAM_DIR}/mock_numa_distance_dir"
    path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance_dir"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_numa_pattern_single_digit_differences() {

    #arrange
    is_intel=0
    LIB_PLATF_CPU_SOCKETS=8
    echo "10 20 20 20 20 20 20 21" > "${PROGRAM_DIR}/mock_numa_distance"
    path_to_numa_distance="${PROGRAM_DIR}/mock_numa_distance"

    #act
    check_2220_numa_topology_intel
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../../lib/check/2220_numa_topology_intel.check
    source "${PROGRAM_DIR}/../../lib/check/2220_numa_topology_intel.check"

}

function set_up() {

    # Default settings - can be overridden by individual tests
    is_intel=1
    LIB_FUNC_IS_INTEL() { return ${is_intel} ; }
    LIB_PLATF_CPU_SOCKETS=8
    path_to_numa_distance="/sys/devices/system/node/node0/distance"

    # Clean up any existing mock files
    rm -f "${PROGRAM_DIR}/mock_numa_distance"
    rm -rf "${PROGRAM_DIR}/mock_numa_distance_dir"

}

function tear_down() {

    rm -f "${PROGRAM_DIR}/mock_numa_distance"
    rm -rf "${PROGRAM_DIR}/mock_numa_distance_dir"

}
