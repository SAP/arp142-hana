#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Check input variables
LIB_PLATF_CPU_SOCKETS=''
LIB_PLATF_CPU_CORESPERSOCKET=''
LIB_PLATF_CPU_THREADSPERCORE=''
LIB_PLATF_POWER_PLATFORM_BASE=''

function provider_ibmpower_smthreading() {
    bashunit::data_set ''  ''  ''  ''        2 'unknown sockets'
    bashunit::data_set 1   ''  ''  ''        2 'unknown cores'
    bashunit::data_set 1   1   ''  ''        2 'unknown threads'
    bashunit::data_set 8   10  8   'POWERX'  2 'unhandled POWER'
    bashunit::data_set 8   10  4   'POWER9'  0 'POWER9 low cores SMT4'
    bashunit::data_set 8   12  4   'POWER9'  0 'POWER9 high cores SMT4'
    bashunit::data_set 8   10  8   'POWER9'  0 'POWER9 low cores SMT8'
    bashunit::data_set 8   12  8   'POWER9'  0 'POWER9 high cores SMT8'
    bashunit::data_set 1   1   4   'POWER10' 0 'POWER10 SMT4'
    bashunit::data_set 1   1   8   'POWER10' 1 'POWER10 SMT8'
    bashunit::data_set 8   14  4   'POWER10' 0 'POWER10 high cores'
}

# Columns: sockets, cores per socket, threads per core, platform, expected RC, label
# @data_provider provider_ibmpower_smthreading
function test_ibmpower_smthreading() {
    LIB_PLATF_CPU_SOCKETS=$1
    LIB_PLATF_CPU_CORESPERSOCKET=$2
    LIB_PLATF_CPU_THREADSPERCORE=$3
    LIB_PLATF_POWER_PLATFORM_BASE=$4
    local -r expected_rc=$5
    local -r label=$6

    if [[ ${LIB_PLATF_POWER_PLATFORM_BASE} == 'POWER10' && ${LIB_PLATF_CPU_THREADSPERCORE} == 8 ]]; then
        bashunit::mock LIB_FUNC_STRINGCONTAIN 1
    else
        bashunit::mock LIB_FUNC_STRINGCONTAIN 0
    fi

    local rc=0
    check_1260_cpu_smthreading_ibmpower || rc=$?
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE
    [[ -n "${_1260_test_loaded:-}" ]] && return 0
    _1260_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1260_cpu_smthreading_ibmpower.check
    source "${PROGRAM_DIR}/../../lib/check/1260_cpu_smthreading_ibmpower.check"
}

function set_up() {
    LIB_PLATF_CPU_SOCKETS=
    LIB_PLATF_CPU_CORESPERSOCKET=
    LIB_PLATF_CPU_THREADSPERCORE=
    LIB_PLATF_POWER_PLATFORM_BASE=
    bashunit::mock LIB_FUNC_IS_IBMPOWER 0
}
