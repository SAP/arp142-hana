#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Columns: OS version, TSX available, cmdline matches, VMware, expected RC, label
function provider_tsx_availability() {
    bashunit::data_set '7.*' 0 0 1 0 'TSX available'
    bashunit::data_set '7.*' 0 0 0 1 'TSX available on VMware'
    bashunit::data_set '7.*' 1 0 1 1 'TSX not available, tsx=on not required'
    bashunit::data_set '8.4' 1 1 1 1 'TSX not available, tsx=on required and specified'
    bashunit::data_set '8.4' 1 0 1 1 'TSX not available, tsx=on required not specified'
}

function mock_grep_tsx_cmdline() {
    printf '%s\n' 'tsx=on'
}

# @data_provider provider_tsx_availability
function test_tsx_availability() {
    OS_VERSION=$1
    local -r tsx_available=$2 cmdline_matches=$3 vmware=$4
    local -r expected_rc=$5 label=$6

    bashunit::mock LIB_FUNC_IS_VIRT_VMWARE "${vmware}"

    if [[ ${tsx_available} -eq 0 ]]; then
        bashunit::mock grep 0
    elif [[ ${cmdline_matches} -eq 1 ]]; then
        bashunit::mock_sequence grep 1 mock_grep_tsx_cmdline
    else
        bashunit::mock grep 1
    fi

    local rc=0
    check_2160_transactional_memory_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_2160_test_loaded:-}" ]] && return 0
    _2160_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2160_transactional_memory_intel.check
    source "${PROGRAM_DIR}/../../lib/check/2160_transactional_memory_intel.check"
}

function set_up() {
    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_RHEL 0
    bashunit::mock LIB_FUNC_IS_SLES 1
    bashunit::mock LIB_FUNC_IS_CLOUD_AMAZON 1
}
