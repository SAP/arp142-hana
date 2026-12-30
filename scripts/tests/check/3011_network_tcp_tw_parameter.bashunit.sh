#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
OS_VERSION=''
mock_os_family=''
mock_tcp_tw_reuse_value=0
mock_tcp_tw_recycle_value=0
mock_tcp_tw_recycle_exists=true

# Columns: OS family, OS version, tcp_tw_reuse, tcp_tw_recycle, recycle available, expected RC, label
function provider_tcp_tw_parameters() {
    bashunit::data_set 'SLES' '12.4' '0' '0' true  0 'SLES 12.4 recommended values'
    bashunit::data_set 'SLES' '12.4' '1' '0' true  1 'SLES 12.4 wrong reuse value'
    bashunit::data_set 'SLES' '12.4' '0' '1' true  1 'SLES 12.4 wrong recycle value'
    bashunit::data_set 'SLES' '15.2' '2' '0' true  0 'SLES 15.2 recommended values'
    bashunit::data_set 'SLES' '15.2' '0' '0' true  1 'SLES 15.2 wrong reuse value'
    bashunit::data_set 'SLES' '15.2' '1' '0' true  1 'SLES 15.2 reuse value 1'
    bashunit::data_set 'RHEL' '7.9'  '0' '0' true  0 'RHEL 7.9 recommended values'
    bashunit::data_set 'RHEL' '8.0'  '0' '0' true  0 'RHEL 8.0 recommended values'
    bashunit::data_set 'RHEL' '8.1'  '2' '0' true  0 'RHEL 8.1 recommended values'
    bashunit::data_set 'RHEL' '8.1'  '0' '0' true  1 'RHEL 8.1 wrong reuse value'
    bashunit::data_set 'RHEL' '9.6'  '2' '0' true  0 'RHEL 9.6 recommended values'
    bashunit::data_set 'SLES' '15.2' '2' '0' false 0 'tcp_tw_recycle not available'
    bashunit::data_set 'SLES' '12.4' '1' '1' true  1 'both parameters wrong'
    bashunit::data_set 'SLES' '15.1' '0' '0' true  0 'SLES 15.1 boundary'
}

# @data_provider provider_tcp_tw_parameters
function test_tcp_tw_parameters() {

    #arrange
    mock_os_family=$1
    OS_VERSION=$2
    mock_tcp_tw_reuse_value=$3
    mock_tcp_tw_recycle_value=$4
    mock_tcp_tw_recycle_exists=$5
    local -r expected_rc=$6
    local -r label=$7
    setup_test

    #act
    local rc=0
    check_3011_network_tcp_tw_parameter || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

# Create mock proc directory structure
function create_mock_files() {
    mkdir -p "${PROGRAM_DIR}/mock_proc_3011/sys/net/ipv4"
    echo "${mock_tcp_tw_reuse_value}" > "${PROGRAM_DIR}/mock_proc_3011/sys/net/ipv4/tcp_tw_reuse"

    if ${mock_tcp_tw_recycle_exists}; then
        echo "${mock_tcp_tw_recycle_value}" > "${PROGRAM_DIR}/mock_proc_3011/sys/net/ipv4/tcp_tw_recycle"
    else
        rm -f "${PROGRAM_DIR}/mock_proc_3011/sys/net/ipv4/tcp_tw_recycle"
    fi
}

function setup_test() {
    create_mock_files
    export path_to_tcp_tw_reuse="${PROGRAM_DIR}/mock_proc_3011/sys/net/ipv4/tcp_tw_reuse"
    export path_to_tcp_tw_recycle="${PROGRAM_DIR}/mock_proc_3011/sys/net/ipv4/tcp_tw_recycle"
    export OS_VERSION

    if [[ ${mock_os_family} == SLES ]]; then
        bashunit::mock LIB_FUNC_IS_SLES 0
        bashunit::mock LIB_FUNC_IS_RHEL 1
    else
        bashunit::mock LIB_FUNC_IS_SLES 1
        bashunit::mock LIB_FUNC_IS_RHEL 0
    fi
}

function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    [[ -n "${_3011_test_loaded:-}" ]] && return 0
    _3011_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3011_network_tcp_tw_parameter.check
    source "${PROGRAM_DIR}/../../lib/check/3011_network_tcp_tw_parameter.check"
}

function set_up() {
    OS_VERSION='12.4'
    mock_os_family='SLES'
    mock_tcp_tw_reuse_value=0
    mock_tcp_tw_recycle_value=0
    mock_tcp_tw_recycle_exists=true
}

function tear_down() {
    rm -rf "${PROGRAM_DIR}/mock_proc_3011"
}
