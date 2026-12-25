#!/usr/bin/env bash
# bashunit: no-parallel-tests
#------------------------------------------------------------------
# Tests for NVMe module loaded check on hyperscalers
#------------------------------------------------------------------
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

[[ -n "${_5200_io_nvme_enabled_hyperscaler_test_loaded:-}" ]] && return 0
_5200_io_nvme_enabled_hyperscaler_test_loaded=true

# Variables to control cloud platform simulation
is_amazon_cloud=1
is_microsoft_cloud=1
is_google_cloud=1

assert_check_processed() {
    local rc=$1
    local context="${2:-}"
    assert_not_equals 99 "${rc}" "Check must be processed${context:+ in }${context}"
}

function test_not_on_hyperscaler() {
    #arrange
    is_amazon_cloud=1
    is_microsoft_cloud=1
    is_google_cloud=1

    #act
    check_5200_io_nvme_enabled_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 3 '' "${rc}"
}

function test_on_hyperscaler_module_loaded() {
    #arrange
    is_microsoft_cloud=0
    mkdir -p "${PROGRAM_DIR}/mock_nvme_module_5200"
    path_to_nvme_module="${PROGRAM_DIR}/mock_nvme_module_5200"

    #act
    check_5200_io_nvme_enabled_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_on_hyperscaler_module_not_loaded() {
    #arrange
    is_microsoft_cloud=0
    path_to_nvme_module="${PROGRAM_DIR}/nonexistent_nvme_module_5200"

    #act
    check_5200_io_nvme_enabled_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 1 '' "${rc}"
}

function set_up_before_script() {
    set +eE

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../../lib/check/5200_io_nvme_enabled_hyperscaler.check
    source "${PROGRAM_DIR}/../../lib/check/5200_io_nvme_enabled_hyperscaler.check"
}

function set_up() {
    # Default path - can be overridden by individual tests
    path_to_nvme_module="/sys/module/nvme_core"
    is_amazon_cloud=1
    is_microsoft_cloud=1
    is_google_cloud=1
    LIB_FUNC_IS_CLOUD_AMAZON() { return ${is_amazon_cloud} ; }
    LIB_FUNC_IS_CLOUD_MICROSOFT() { return ${is_microsoft_cloud} ; }
    LIB_FUNC_IS_CLOUD_GOOGLE() { return ${is_google_cloud} ; }

    # Clean up any existing mock directories
    rm -rf "${PROGRAM_DIR}/mock_nvme_module_5200"
}

function tear_down_after_script() {
    rm -rf "${PROGRAM_DIR}/mock_nvme_module_5200"
}
