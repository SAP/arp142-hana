#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

[[ -n "${_2510_kernel_semaphores_test_loaded:-}" ]] && return 0
_2510_kernel_semaphores_test_loaded=true

# Mock variables
path_to_kernel_sem=''

assert_check_processed() {
    local rc=$1
    local context="${2:-}"
    assert_not_equals 99 "${rc}" "Check must be processed${context:+ in }${context}"
}

function test_recommended_values() {

    #arrange
    echo "32000 1024000000 500 32000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_rhel79_recommended_values() {

    #arrange
    bashunit::mock LIB_FUNC_IS_RHEL true
    OS_VERSION='7.9'
    echo "1250 256000 100 1024" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}" "RHEL 7.9"
    assert_exit_code 0 '' "${rc}"
}

function test_semmsl_too_low() {

    #arrange
    echo "16000 1024000000 500 32000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_semmns_too_low() {

    #arrange
    echo "32000 512000000 500 32000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_semopm_too_low() {

    #arrange
    echo "32000 1024000000 250 32000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_semmni_too_low() {

    #arrange
    echo "32000 1024000000 500 16000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_multiple_values_too_low() {

    #arrange
    echo "16000 512000000 250 16000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_all_values_higher_than_recommended() {

    #arrange
    echo "64000 2048000000 1000 64000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_semmsl_higher() {

    #arrange
    echo "64000 1024000000 500 32000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_semmns_higher() {

    #arrange
    echo "32000 2048000000 500 32000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_mixed_some_low_some_ok() {

    #arrange
    echo "32000 512000000 500 16000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_insufficient_parameters() {

    #arrange
    echo "32000 1024000000 500" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_boundary_values_exact_match() {

    #arrange
    echo "32000 1024000000 500 32000" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_boundary_values_one_above() {

    #arrange
    echo "32001 1024000001 501 32001" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_boundary_values_one_below() {

    #arrange
    echo "31999 1023999999 499 31999" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    #act
    check_2510_kernel_semaphores
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../../lib/check/2510_kernel_semaphores.check
    source "${PROGRAM_DIR}/../../lib/check/2510_kernel_semaphores.check"

}

function set_up() {

    # Default path - can be overridden by individual tests
    OS_VERSION=''
    LIB_FUNC_IS_RHEL() { return 1; }
    path_to_kernel_sem="/proc/sys/kernel/sem"
    echo "32000 1024000000 500 32000" > "${PROGRAM_DIR}/mock_kernel_sem"

}

function tear_down() {

    rm -f "${PROGRAM_DIR}/mock_kernel_sem"

}
