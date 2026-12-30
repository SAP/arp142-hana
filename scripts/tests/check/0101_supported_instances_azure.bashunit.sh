#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
LIB_PLATF_NAME=''

# Mock functions
LIB_FUNC_IS_CLOUD_MICROSOFT() { return 0 ; }

LIB_FUNC_IS_VIRT_MICROSOFT() { return 0 ; }

function provider_azure_vm() {
    bashunit::data_set 'Standard_D2s_v3' 2 'unsupported VM'
    bashunit::data_set 'Standard_M64s' 0 'supported VM'
    bashunit::data_set 'Standard_M64MS' 0 'uppercase supported VM'
    bashunit::data_set 'Standard_D64ds_v5' 0 'new certified v5 VM'
    bashunit::data_set 'Standard_M256ls_v4' 0 'new certified v4 VM'
    bashunit::data_set 'Standard_GS5' 1 'previous generation VM'
}

# @data_provider provider_azure_vm
function test_VM_instances() {
    #arrange
    LIB_PLATF_NAME=$1
    local -r expected_rc=$2
    local -r label=$3

    #act
    local rc=0
    check_0101_supported_instances_azure || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function provider_azure_bare_metal() {
    bashunit::data_set 'Standard_S1000' 2 'unsupported bare metal'
    bashunit::data_set 'Standard_S384' 1 'previous generation bare metal'
    bashunit::data_set 'Standard_S448ma' 0 'supported bare metal'
}

# @data_provider provider_azure_bare_metal
function test_BareMetal_instances() {
    #arrange
    LIB_PLATF_NAME=$1
    local -r expected_rc=$2
    local -r label=$3
    bashunit::mock LIB_FUNC_IS_VIRT_MICROSOFT 1

    #act
    local rc=0
    check_0101_supported_instances_azure || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0101_test_loaded:-}" ]] && return 0
    _0101_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0101_supported_instances_azure.check
    source "${PROGRAM_DIR}/../../lib/check/0101_supported_instances_azure.check"

}

function set_up() {

    # Reset mock variables
    LIB_PLATF_NAME=

}
