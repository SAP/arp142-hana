#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
LIB_PLATF_ARCHITECTURE=''
LIB_PLATF_POWER_PLATFORM_BASE=''
OS_VERSION=''

# Mock functions
LIB_FUNC_IS_IBMPOWER() { return 0 ; }
LIB_FUNC_IS_SLES() { return 0 ; }
LIB_FUNC_IS_CLOUD_IBM() { return 1 ; }

# Columns: architecture, power platform base, SLES version, expected RC, label
function provider_ibmpower_sles() {
    bashunit::data_set 'ppc64'   'POWER7'  '11.3' 2 'POWER7 big endian'
    bashunit::data_set 'ppc64'   'POWER9'  ''     2 'POWER9 big endian'
    bashunit::data_set 'ppc64le' 'POWER7'  '11.4' 2 'POWER7 little endian'
    bashunit::data_set 'ppc64le' 'POWER8'  '12.5' 2 'POWER8 little endian'
    bashunit::data_set 'ppc64le' 'POWER9'  '12.2' 2 'POWER9 unsupported SLES'
    bashunit::data_set 'ppc64le' 'POWER9'  '15.6' 0 'POWER9 supported SLES'
    bashunit::data_set 'ppc64le' 'POWER10' '12.2' 2 'POWER10 unsupported SLES'
    bashunit::data_set 'ppc64le' 'POWER10' '15.5' 0 'POWER10 supported SLES'
    bashunit::data_set ''        'POWER6'  ''     2 'unsupported POWER generation'
    bashunit::data_set 'ppc65le' 'POWER9'  ''     2 'unsupported architecture'
    bashunit::data_set 'ppc64le' 'POWER90' '15.7' 2 'unhandled environment'
    bashunit::data_set 'ppc64le' 'POWER9'  '15.9' 2 'unhandled SLES version'
}

# @data_provider provider_ibmpower_sles
function test_ibmpower_sles_support() {

    #arrange
    LIB_PLATF_ARCHITECTURE=$1
    LIB_PLATF_POWER_PLATFORM_BASE=$2
    OS_VERSION=$3
    local -r expected_rc=$4
    local -r label=$5

    #act
    local rc=0
    check_0004_os_hana_support_sles_ibmpower || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

# Columns: power platform base, SLES version, expected RC, label
function provider_ibmcloud_sles() {
    bashunit::data_set 'POWER9'  '12.4' 2 'IBM Cloud POWER9 unsupported'
    bashunit::data_set 'POWER9'  '15.5' 0 'IBM Cloud POWER9 supported'
    bashunit::data_set 'POWER10' '12.5' 2 'IBM Cloud POWER10 unsupported'
    bashunit::data_set 'POWER10' '15.6' 0 'IBM Cloud POWER10 supported'
}

# @data_provider provider_ibmcloud_sles
function test_ibmcloud_sles_support() {

    #arrange
    LIB_PLATF_ARCHITECTURE='ppc64le'
    LIB_PLATF_POWER_PLATFORM_BASE=$1
    OS_VERSION=$2
    local -r expected_rc=$3
    local -r label=$4
    bashunit::mock LIB_FUNC_IS_CLOUD_IBM 0

    #act
    local rc=0
    check_0004_os_hana_support_sles_ibmpower || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0004_test_loaded:-}" ]] && return 0
    _0004_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0004_os_hana_support_sles_ibmpower.check
    source "${PROGRAM_DIR}/../../lib/check/0004_os_hana_support_sles_ibmpower.check"

}

function set_up() {

    # Reset mock variables
    LIB_PLATF_ARCHITECTURE=
    LIB_PLATF_POWER_PLATFORM_BASE=
    OS_VERSION=

}
