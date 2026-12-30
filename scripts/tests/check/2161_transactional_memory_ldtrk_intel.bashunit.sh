#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Input consumed by the check
LIB_PLATF_CPU_MODELID=0

# Columns: CPU model ID, CPU flags, expected RC, label
function provider_tsxldtrk() {
    bashunit::data_set 142 '' 3 'tsxldtrk not supported'
    bashunit::data_set 143 $'rtm\ntsxldtrk' 0 'TSX and tsxldtrk available'
    bashunit::data_set 143 'rtm' 1 'TSX available but ldtrk not'
    bashunit::data_set 143 'tsxldtrk' 1 'TSX not available but ldtrk is'
}

# @data_provider provider_tsxldtrk
function test_tsxldtrk_support() {
    LIB_PLATF_CPU_MODELID=$1
    local -r cpu_flags_input=$2 expected_rc=$3 label=$4

    if [[ -n ${cpu_flags_input} ]]; then
        bashunit::mock grep <<< "${cpu_flags_input}"
    else
        bashunit::mock grep 1
    fi

    local rc=0
    check_2161_transactional_memory_ldtrk_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_2161_test_loaded:-}" ]] && return 0
    _2161_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2161_transactional_memory_ldtrk_intel.check
    source "${PROGRAM_DIR}/../../lib/check/2161_transactional_memory_ldtrk_intel.check"
}

function set_up() {
    LIB_PLATF_CPU_MODELID=0
    bashunit::mock LIB_FUNC_IS_INTEL 0
}
