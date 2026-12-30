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
LIB_FUNC_IS_CLOUD_GOOGLE() { return 0 ; }

LIB_FUNC_IS_VIRT_KVM() { return 0 ; }

function test_not_on_google_cloud() {

    #arrange
    bashunit::mock LIB_FUNC_IS_CLOUD_GOOGLE 1

    #act
    local rc=0
    check_0104_supported_instances_gcp || rc=$?

    #assert
    assert_check_processed "${rc}" 'not on Google Cloud'
    assert_exit_code 3 'Expected RC=3 (skipped) when not on Google Cloud' "${rc}"
}

function provider_gcp_vm() {
    bashunit::data_set 'm1-megamem-12' 2 'unsupported VM'
    bashunit::data_set 'm2-ultramem-208' 0 'supported VM'
    bashunit::data_set 'n2-highmem-64' 1 'previous generation VM'
}

# @data_provider provider_gcp_vm
function test_VM_instances() {
    #arrange
    LIB_PLATF_NAME=$1
    local -r expected_rc=$2
    local -r label=$3

    #act
    local rc=0
    check_0104_supported_instances_gcp || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function provider_gcp_bare_metal() {
    bashunit::data_set 'o0-ultramem-001-metal' 2 'unsupported bare metal'
    bashunit::data_set 'o2-ultramem-896-metal' 0 'supported bare metal'
    bashunit::data_set 'x5-688-12T-metal' 0 'supported x5 bare metal'
}

# @data_provider provider_gcp_bare_metal
function test_BareMetal_instances() {
    #arrange
    LIB_PLATF_NAME=$1
    local -r expected_rc=$2
    local -r label=$3
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 1

    #act
    local rc=0
    check_0104_supported_instances_gcp || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0104_test_loaded:-}" ]] && return 0
    _0104_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0104_supported_instances_gcp.check
    source "${PROGRAM_DIR}/../../lib/check/0104_supported_instances_gcp.check"

}

function set_up() {

    # Reset mock variables
    LIB_PLATF_NAME=

}
