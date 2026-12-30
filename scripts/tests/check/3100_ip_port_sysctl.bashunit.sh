#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "${PROGRAM_DIR}" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Columns: sysctl matches, expected RC, label
function provider_sysctl_configuration() {
    bashunit::data_set '' 0 'neither parameter configured'
    bashunit::data_set 'net.ipv4.ip_local_port_range = 9000 65500' 1 'port range only'
    bashunit::data_set 'net.ipv4.ip_local_reserved_ports = 40000,40001' 1 'reserved ports only'
    bashunit::data_set $'net.ipv4.ip_local_port_range = 9000 65500\nnet.ipv4.ip_local_reserved_ports = 40000,40001' 1 'both parameters configured'
    bashunit::data_set $'   net.ipv4.ip_local_port_range    = 9000 65500\n\tnet.ipv4.ip_local_reserved_ports\t=\t40000,40001' 1 'both parameters with whitespace'
}

# @data_provider provider_sysctl_configuration
function test_sysctl_configuration() {
    #arrange
    local -r matches=$1 expected_rc=$2 label=$3
    bashunit::mock grep <<< "${matches}"
    bashunit::spy logCheckWarning
    bashunit::spy logCheckOk

    #act
    local rc=0
    check_3100_ip_port_sysctl || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
    if [[ ${expected_rc} -eq 0 ]]; then
        assert_have_been_called_times 0 logCheckWarning
        assert_have_been_called_with_any logCheckOk 'sysctl parameters net.ipv4.ip_local_* set as recommended and should be handled by SAP Host Agent (SAP Note #2382421)'
    else
        assert_have_been_called_with_any logCheckWarning 'sysctl parameters net.ipv4.ip_local_* NOT set as recommended and therefore NOT handled by SAP Host Agent (SAP Note #2382421)'
    fi
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3100_test_loaded:-}" ]] && return 0
    _3100_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3100_ip_port_sysctl.check
    source "${PROGRAM_DIR}/../../lib/check/3100_ip_port_sysctl.check"
}
