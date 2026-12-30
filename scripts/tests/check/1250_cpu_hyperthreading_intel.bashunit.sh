#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
LIB_PLATF_CPU_SOCKETS=''
LIB_PLATF_CPU_THREADSPERCORE=''
LIB_PLATF_NAME=''
LIB_PLATF_CPU_MODELID=''
LIB_PLATF_CPU_STEPID=''

function test_precondition_hyperscaler_skip() {

    #arrange
    bashunit::mock LIB_FUNC_IS_CLOUD_AMAZON 0

    #act
    local rc=0
    check_1250_cpu_hyperthreading_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'hyperscaler cloud'
    assert_exit_code 3 'Expected RC=3 (skipped) for hyperscaler cloud' "${rc}"
}

# Columns: sockets, threads per core, platform name, model ID, stepping ID, expected RC, label
function provider_intel_hyperthreading() {
    bashunit::data_set ''   ''  ''               '' '' 1 'unknown sockets'
    bashunit::data_set 4    ''  ''               '' '' 1 'unknown threads'
    bashunit::data_set 8    1   ''               '' '' 1 '8 sockets HT off'
    bashunit::data_set 8    2   ''               '' '' 0 '8 sockets HT on'
    bashunit::data_set 16   2   ''               '' '' 2 '16 sockets HT on'
    bashunit::data_set 16   1   ''               '' '' 0 '16 sockets HT off'
    bashunit::data_set 12   1   'Superdome Flex'  85 4  1 'SDFlex SKL 12 sockets HT off'
    bashunit::data_set 12   2   'Superdome Flex'  85 7  0 'SDFlex CLX 12 sockets HT on'
    bashunit::data_set 20   1   'Superdome Flex'  85 4  0 'SDFlex SKL 20 sockets HT off'
    bashunit::data_set 20   2   'Superdome Flex'  85 7  2 'SDFlex CLX 20 sockets HT on'
    bashunit::data_set 12   2   'Superdome Flex'  85 3  2 'SDFlex non-SKL 12 sockets HT on'
    bashunit::data_set 12   1   'Superdome Flex'  85 3  0 'SDFlex non-SKL 12 sockets HT off'
}

# @data_provider provider_intel_hyperthreading
function test_intel_hyperthreading() {

    #arrange
    LIB_PLATF_CPU_SOCKETS=$1
    LIB_PLATF_CPU_THREADSPERCORE=$2
    LIB_PLATF_NAME=$3
    LIB_PLATF_CPU_MODELID=$4
    LIB_PLATF_CPU_STEPID=$5
    local -r expected_rc=$6 label=$7

    #act
    local rc=0
    check_1250_cpu_hyperthreading_intel || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_1250_test_loaded:-}" ]] && return 0
    _1250_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1250_cpu_hyperthreading_intel.check
    source "${PROGRAM_DIR}/../../lib/check/1250_cpu_hyperthreading_intel.check"

}

function set_up() {

    # Reset mock variables
    LIB_PLATF_CPU_SOCKETS=
    LIB_PLATF_CPU_THREADSPERCORE=
    LIB_PLATF_NAME=
    LIB_PLATF_CPU_MODELID=
    LIB_PLATF_CPU_STEPID=

    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_BARE_METAL 0
    bashunit::mock LIB_FUNC_IS_CLOUD_AMAZON 1
    bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT 1
    bashunit::mock LIB_FUNC_IS_CLOUD_GOOGLE 1
    bashunit::mock LIB_FUNC_IS_CLOUD_IBM 1

}
