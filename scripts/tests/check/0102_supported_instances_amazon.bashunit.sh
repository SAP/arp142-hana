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
LIB_FUNC_IS_CLOUD_AMAZON() { return 0 ; }

LIB_FUNC_IS_VIRT_KVM() { return 0 ; }

LIB_FUNC_IS_VIRT_XEN() { return 0 ; }


function provider_amazon_vm() {
    bashunit::data_set 't2.micro' 2 'unsupported VM'
    bashunit::data_set 'x1.32xlarge' 1 'previous generation VM'
    bashunit::data_set 'r4.16xlarge' 1 'previous generation VM r4'
    bashunit::data_set 'x2idn.32xlarge' 0 'supported VM'
}

# @data_provider provider_amazon_vm
function test_VM_instances() {
    #arrange
    LIB_PLATF_NAME=$1
    local -r expected_rc=$2
    local -r label=$3

    #act
    local rc=0
    check_0102_supported_instances_amazon || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function provider_amazon_bare_metal() {
    bashunit::data_set 'x-18tb1.metal' 2 'unsupported bare metal'
    bashunit::data_set 'u-18tb1.metal' 0 'supported bare metal'
}

# @data_provider provider_amazon_bare_metal
function test_BareMetal_instances() {
    #arrange
    LIB_PLATF_NAME=$1
    local -r expected_rc=$2
    local -r label=$3
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 1
    bashunit::mock LIB_FUNC_IS_VIRT_XEN 1

    #act
    local rc=0
    check_0102_supported_instances_amazon || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0102_test_loaded:-}" ]] && return 0
    _0102_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0102_supported_instances_amazon.check
    source "${PROGRAM_DIR}/../../lib/check/0102_supported_instances_amazon.check"

}

function set_up() {

    # Reset mock variables
    LIB_PLATF_NAME=

}
