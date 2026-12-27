#!/usr/bin/env bash
# bashunit: no-parallel-tests
#------------------------------------------------------------------
# Tests for NVMe I/O timeout parameter check on hyperscalers
#------------------------------------------------------------------
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

[[ -n "${_5210_io_nvme_parameter_hyperscaler_test_loaded:-}" ]] && return 0
_5210_io_nvme_parameter_hyperscaler_test_loaded=true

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
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 3 '' "${rc}"
}

function test_nvme_timeout_file_not_found() {
    #arrange
    is_microsoft_cloud=0
    path_to_nvme_timeout="${PROGRAM_DIR}/nonexistent_nvme_timeout"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 3 '' "${rc}"
}

function test_recommended_value_exact_match() {
    #arrange
    is_microsoft_cloud=0
    echo "240" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_value_higher_than_recommended() {
    #arrange
    is_microsoft_cloud=0
    echo "300" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_value_lower_than_recommended() {
    #arrange
    is_microsoft_cloud=0
    echo "200" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_boundary_value_one_below() {
    #arrange
    is_microsoft_cloud=0
    echo "239" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_boundary_value_one_above() {
    #arrange
    is_microsoft_cloud=0
    echo "241" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_empty_file() {
    #arrange
    is_microsoft_cloud=0
    echo "" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_zero_value() {
    #arrange
    is_microsoft_cloud=0
    echo "0" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_value_with_whitespace() {
    #arrange
    is_microsoft_cloud=0
    echo " 240 " > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_very_large_value() {
    #arrange
    is_microsoft_cloud=0
    echo "999999" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"

    #act
    check_5210_io_nvme_parameter_hyperscaler
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function set_up_before_script() {
    set +eE

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../../lib/check/5210_io_nvme_parameter_hyperscaler.check
    source "${PROGRAM_DIR}/../../lib/check/5210_io_nvme_parameter_hyperscaler.check"
}

function set_up() {
    # Default path - can be overridden by individual tests
    path_to_nvme_timeout="/sys/module/nvme_core/parameters/io_timeout"
    is_amazon_cloud=1
    is_microsoft_cloud=1
    is_google_cloud=1
    LIB_FUNC_IS_CLOUD_AMAZON() { return ${is_amazon_cloud} ; }
    LIB_FUNC_IS_CLOUD_MICROSOFT() { return ${is_microsoft_cloud} ; }
    LIB_FUNC_IS_CLOUD_GOOGLE() { return ${is_google_cloud} ; }

    # Clean up any existing mock files
    rm -f "${PROGRAM_DIR}/mock_nvme_timeout_5210"
}

function tear_down_after_script() {
    rm -f "${PROGRAM_DIR}/mock_nvme_timeout_5210"
}
