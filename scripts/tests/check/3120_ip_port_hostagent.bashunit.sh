#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

path_to_host_profile=''

# Argument-dependent helpers retain real trimming and membership behavior.
LIB_FUNC_TRIM_LEFT() { printf '%s' "${1#"${1%%[![:space:]]*}"}"; }
LIB_FUNC_TRIM() {
    local value
    value=$(LIB_FUNC_TRIM_LEFT "$1")
    printf '%s' "${value%"${value##*[![:space:]]}"}"
}
LIB_FUNC_STRINGCONTAIN() { [[ "$1" == *"$2"* ]]; }

function test_not_root_user() {
    #arrange
    bashunit::mock LIB_FUNC_IS_ROOT 1
    bashunit::spy logCheckError

    #act
    local rc=0
    check_3120_ip_port_hostagent || rc=$?

    #assert
    assert_check_processed "${rc}" 'not root user'
    assert_exit_code 2 'Expected RC=2 when root is required' "${rc}"
    assert_have_been_called_with_any logCheckError 'ROOT required - Host Agent configuration file not readable (SAP Note #401162)'
}

function test_host_profile_not_found() {
    #arrange
    rm -f "${path_to_host_profile}"

    #act
    local rc=0
    check_3120_ip_port_hostagent || rc=$?

    #assert
    assert_check_processed "${rc}" 'host profile not found'
    assert_exit_code 3 'Expected RC=3 for missing host profile' "${rc}"
}

# Columns: host profile contents, expected RC, label
function provider_host_profile_configuration() {
    bashunit::data_set 'reserved_port/enable = false' 3 'port reservation disabled'
    bashunit::data_set $'reserved_port/enable = true\nreserved_port/product_list = HANA,ABAP,J2EE\nreserved_port/instance_list = 00,01,02' 0 'valid configuration'
    bashunit::data_set $'reserved_port/enable = true\nreserved_port/product_list = HANA,INVALID_PRODUCT,ABAP\nreserved_port/instance_list = 00,01' 1 'invalid product list'
    bashunit::data_set $'reserved_port/enable = true\nreserved_port/instance_list = 00,01' 1 'missing product list'
    bashunit::data_set $'reserved_port/enable = true\nreserved_port/product_list = HANA,ABAP' 1 'missing instance list'
    bashunit::data_set $'reserved_port/enable = true\nreserved_port/product_list =\nreserved_port/instance_list = 00,01' 1 'empty product list'
    bashunit::data_set $'reserved_port/enable = true\nreserved_port/product_list = HANA,HANAREP,XSA,ABAP,J2EE,SUITE,ETD,MDM,SYBASE,MAXDB,ORACLE,DB2,TREX,CONTENTSRV,BO,B1\nreserved_port/instance_list = 00,01,02,03,04,05' 0 'all valid products'
    bashunit::data_set $'reserved_port/enable = true\nreserved_port/product_list = HANA,INVALID1,ABAP,INVALID2\nreserved_port/instance_list = 00,01' 1 'mixed valid and invalid products'
    bashunit::data_set $'reserved_port/enable = true\nreserved_port/product_list =  HANA , ABAP , J2EE\nreserved_port/instance_list = 00,01' 0 'whitespace in product list'
}

# @data_provider provider_host_profile_configuration
function test_host_profile_configuration() {
    #arrange
    local -r profile=$1 expected_rc=$2 label=$3
    printf '%s\n' "${profile}" > "${path_to_host_profile}"

    #act
    local rc=0
    check_3120_ip_port_hostagent || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3120_test_loaded:-}" ]] && return 0
    _3120_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3120_ip_port_hostagent.check
    source "${PROGRAM_DIR}/../../lib/check/3120_ip_port_hostagent.check"
}

function set_up() {
    path_to_host_profile="${PROGRAM_DIR}/mock_host_profile_3120"
    : > "${path_to_host_profile}"
    bashunit::mock LIB_FUNC_IS_ROOT 0
}

function tear_down() {
    rm -f "${path_to_host_profile}"
}
