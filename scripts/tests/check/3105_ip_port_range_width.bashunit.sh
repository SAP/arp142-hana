#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

path_to_ip_local_port_range=''

# Columns: port range, expected RC, label
function provider_port_range_width() {
    bashunit::data_set '10000 50000' 0 'width exactly 40000'
    bashunit::data_set '20000 65000' 0 'width 45000 above 40000'
    bashunit::data_set '9000 65499' 0 'SAP recommended range 9000-65499'
    bashunit::data_set '32768 60999' 1 'width 28231 below 40000'
    bashunit::data_set '0 39999' 1 'width 39999 just under 40000'
    bashunit::data_set $'32768\t60999' 1 'Linux default range with tab separator'
}

# @data_provider provider_port_range_width
function test_port_range_width() {
    #arrange
    local -r port_range=$1 expected_rc=$2 label=$3
    printf '%s\n' "${port_range}" > "${path_to_ip_local_port_range}"

    #act
    local rc=0
    check_3105_ip_port_range_width || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3105_test_loaded:-}" ]] && return 0
    _3105_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3105_ip_port_range_width.check
    source "${PROGRAM_DIR}/../../lib/check/3105_ip_port_range_width.check"
}

function set_up() {
    mkdir -p "${PROGRAM_DIR}/mock_proc_3105/sys/net/ipv4"
    path_to_ip_local_port_range="${PROGRAM_DIR}/mock_proc_3105/sys/net/ipv4/ip_local_port_range"
}

function tear_down_after_script() {
    rm -rf "${PROGRAM_DIR}/mock_proc_3105"
}
