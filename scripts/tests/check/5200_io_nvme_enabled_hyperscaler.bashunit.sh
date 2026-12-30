#!/usr/bin/env bash
# bashunit: no-parallel-tests
# shellcheck disable=SC2329
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Variables to control cloud platform simulation
is_amazon_cloud=1
is_microsoft_cloud=1
is_google_cloud=1

# Columns: is_microsoft_cloud rc (0=yes), nvme module path, expected RC, label
function provider_nvme_hyperscaler() {
    bashunit::data_set 1 "${PROGRAM_DIR}/mock_nvme_module_5200" 3 'not on hyperscaler'
    bashunit::data_set 0 "${PROGRAM_DIR}/mock_nvme_module_5200" 0 'hyperscaler module loaded'
    bashunit::data_set 0 "${PROGRAM_DIR}/nonexistent_nvme_module_5200" 1 'hyperscaler module not loaded'
}

# @data_provider provider_nvme_hyperscaler
function test_nvme_enabled_hyperscaler() {
    #arrange
    is_microsoft_cloud=$1
    path_to_nvme_module=$2
    local -r expected_rc=$3
    local -r label=$4

    #act
    local rc=0
    check_5200_io_nvme_enabled_hyperscaler || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5200_test_loaded:-}" ]] && return 0
    _5200_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/5200_io_nvme_enabled_hyperscaler.check
    source "${PROGRAM_DIR}/../../lib/check/5200_io_nvme_enabled_hyperscaler.check"
}

function set_up() {
    path_to_nvme_module="/sys/module/nvme_core"
    is_amazon_cloud=1
    is_microsoft_cloud=1
    is_google_cloud=1
    LIB_FUNC_IS_CLOUD_AMAZON() { return "${is_amazon_cloud}" ; }
    LIB_FUNC_IS_CLOUD_MICROSOFT() { return "${is_microsoft_cloud}" ; }
    LIB_FUNC_IS_CLOUD_GOOGLE() { return "${is_google_cloud}" ; }

    mkdir -p "${PROGRAM_DIR}/mock_nvme_module_5200"
}

function tear_down_after_script() {
    rm -rf "${PROGRAM_DIR}/mock_nvme_module_5200"
}
