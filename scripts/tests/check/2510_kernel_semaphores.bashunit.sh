#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

OS_VERSION=''
path_to_kernel_sem=''

# Columns: semaphore values, expected RC, label
function provider_kernel_semaphores() {
    bashunit::data_set '32000 1024000000 500 32000' 0 'recommended values'
    bashunit::data_set '16000 1024000000 500 32000' 2 'SEMMSL too low'
    bashunit::data_set '32000 512000000 500 32000' 2 'SEMMNS too low'
    bashunit::data_set '32000 1024000000 250 32000' 2 'SEMOPM too low'
    bashunit::data_set '32000 1024000000 500 16000' 2 'SEMMNI too low'
    bashunit::data_set '16000 512000000 250 16000' 2 'multiple values too low'
    bashunit::data_set '64000 2048000000 1000 64000' 0 'all values above recommended'
    bashunit::data_set '64000 1024000000 500 32000' 0 'SEMMSL higher'
    bashunit::data_set '32000 2048000000 500 32000' 0 'SEMMNS higher'
    bashunit::data_set '32000 512000000 500 16000' 2 'mixed low and recommended values'
    bashunit::data_set '32000 1024000000 500' 2 'insufficient parameters'
    bashunit::data_set '32000 1024000000 500 32000' 0 'boundary values exact match'
    bashunit::data_set '32001 1024000001 501 32001' 0 'boundary values one above'
    bashunit::data_set '31999 1023999999 499 31999' 2 'boundary values one below'
}

# @data_provider provider_kernel_semaphores
function test_kernel_semaphores() {
    local -r sem_values=$1
    local -r expected_rc=$2 label=$3
    echo "${sem_values}" > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    local rc=0
    check_2510_kernel_semaphores || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_rhel79_recommended_values() {
    bashunit::mock LIB_FUNC_IS_RHEL 0
    OS_VERSION='7.9'
    echo '1250 256000 100 1024' > "${PROGRAM_DIR}/mock_kernel_sem"
    path_to_kernel_sem="${PROGRAM_DIR}/mock_kernel_sem"

    local rc=0
    check_2510_kernel_semaphores || rc=$?

    assert_check_processed "${rc}" 'RHEL 7.9'
    assert_exit_code 0 'Expected RC=0 for RHEL 7.9 recommended values' "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_2510_test_loaded:-}" ]] && return 0
    _2510_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2510_kernel_semaphores.check
    source "${PROGRAM_DIR}/../../lib/check/2510_kernel_semaphores.check"
}

function set_up() {
    OS_VERSION=''
    path_to_kernel_sem='/proc/sys/kernel/sem'
    bashunit::mock LIB_FUNC_IS_RHEL 1
    echo '32000 1024000000 500 32000' > "${PROGRAM_DIR}/mock_kernel_sem"
}

function tear_down() {
    rm -f "${PROGRAM_DIR}/mock_kernel_sem"
}
