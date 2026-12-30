#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Variables to control cloud platform simulation
is_amazon_cloud=1
is_microsoft_cloud=1
is_google_cloud=1

LIB_FUNC_IS_CLOUD_AMAZON() { return "${is_amazon_cloud}"; }
LIB_FUNC_IS_CLOUD_MICROSOFT() { return "${is_microsoft_cloud}"; }
LIB_FUNC_IS_CLOUD_GOOGLE() { return "${is_google_cloud}"; }

function test_not_on_hyperscaler() {
    #arrange
    is_amazon_cloud=1
    is_microsoft_cloud=1
    is_google_cloud=1

    #act
    local rc=0
    check_5210_io_nvme_parameter_hyperscaler || rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 3 '' "${rc}"
}

function test_nvme_timeout_file_not_found() {
    #arrange
    is_microsoft_cloud=0
    path_to_nvme_timeout="${PROGRAM_DIR}/nonexistent_nvme_timeout"

    #act
    local rc=0
    check_5210_io_nvme_parameter_hyperscaler || rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 3 '' "${rc}"
}

# Columns: file content, expected RC, label
function provider_nvme_timeout_value() {
    bashunit::data_set '240'    0 'exact match'
    bashunit::data_set '300'    0 'higher than recommended'
    bashunit::data_set '200'    2 'lower than recommended'
    bashunit::data_set '239'    2 'one below boundary'
    bashunit::data_set '241'    0 'one above boundary'
    bashunit::data_set ''       2 'empty file'
    bashunit::data_set '0'      2 'zero value'
    bashunit::data_set ' 240 '  0 'value with whitespace'
    bashunit::data_set '999999' 0 'very large value'
}

# @data_provider provider_nvme_timeout_value
function test_nvme_timeout_value() {
    #arrange
    is_microsoft_cloud=0
    echo "$1" > "${PROGRAM_DIR}/mock_nvme_timeout_5210"
    path_to_nvme_timeout="${PROGRAM_DIR}/mock_nvme_timeout_5210"
    local -r expected_rc=$2
    local -r label=$3

    #act
    local rc=0
    check_5210_io_nvme_parameter_hyperscaler || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5210_test_loaded:-}" ]] && return 0
    _5210_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/5210_io_nvme_parameter_hyperscaler.check
    source "${PROGRAM_DIR}/../../lib/check/5210_io_nvme_parameter_hyperscaler.check"
}

function set_up() {
    # Default path - can be overridden by individual tests
    path_to_nvme_timeout="/sys/module/nvme_core/parameters/io_timeout"
    is_amazon_cloud=1
    is_microsoft_cloud=1
    is_google_cloud=1

    # Clean up any existing mock files
    rm -f "${PROGRAM_DIR}/mock_nvme_timeout_5210"
}

function tear_down_after_script() {
    rm -f "${PROGRAM_DIR}/mock_nvme_timeout_5210"
}
