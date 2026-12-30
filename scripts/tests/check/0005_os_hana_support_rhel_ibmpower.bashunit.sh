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
LIB_FUNC_IS_RHEL() { return 0 ; }
LIB_FUNC_IS_CLOUD_IBM() { return 1 ; }

# Columns: architecture, power platform base, RHEL version, expected RC, label
function provider_ibmpower_rhel() {
    bashunit::data_set 'ppc64'   ''        ''     2 'big endian'
    bashunit::data_set 'ppc64le' 'POWER7'  ''     2 'POWER7'
    bashunit::data_set 'ppc64le' 'POWER8'  ''     2 'POWER8'
    bashunit::data_set 'ppc64le' 'POWER9'  '7.9'  2 'POWER9 unsupported RHEL'
    bashunit::data_set 'ppc64le' 'POWER9'  '8.8'  0 'POWER9 supported RHEL'
    bashunit::data_set 'ppc64le' 'POWER10' '7.9'  2 'POWER10 unsupported RHEL'
    bashunit::data_set 'ppc64le' 'POWER10' '8.10' 0 'POWER10 supported RHEL'
    bashunit::data_set 'ppc64le' 'POWER10' '9.8'  0 'POWER10 RHEL 9.8 supported'
    bashunit::data_set 'ppc64le' 'POWER11' '10.0' 0 'POWER11 RHEL 10.0 supported'
    bashunit::data_set 'ppc64le' 'POWER11' '10.2' 0 'POWER11 RHEL 10.2 supported'
    bashunit::data_set 'ppc64le' 'POWER11' '9.4'  2 'POWER11 RHEL 9.x not supported'
    bashunit::data_set 'ppc64le' 'POWERx'  ''     2 'unsupported POWER generation'
    bashunit::data_set 'ppc65le' 'POWER9'  ''     2 'unsupported architecture'
    bashunit::data_set 'ppc64le' 'POWER90' '8.2'  2 'unhandled environment'
    bashunit::data_set 'ppc64le' 'POWER9'  '8.9'  2 'unhandled RHEL version'
}

# @data_provider provider_ibmpower_rhel
function test_ibmpower_rhel_support() {
    #arrange
    LIB_PLATF_ARCHITECTURE=$1
    LIB_PLATF_POWER_PLATFORM_BASE=$2
    OS_VERSION=$3
    local -r expected_rc=$4
    local -r label=$5

    #act
    local rc=0
    check_0005_os_hana_support_rhel_ibmpower || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

# Columns: power platform base, RHEL version, expected RC, label
function provider_ibmcloud_rhel() {
    bashunit::data_set 'POWER9'  '7.9'  2 'IBM Cloud POWER9 unsupported'
    bashunit::data_set 'POWER9'  '8.10' 0 'IBM Cloud POWER9 supported'
    bashunit::data_set 'POWER10' '7.9'  2 'IBM Cloud POWER10 unsupported'
    bashunit::data_set 'POWER10' '9.4'  0 'IBM Cloud POWER10 supported'
}

# @data_provider provider_ibmcloud_rhel
function test_ibmcloud_rhel_support() {
    #arrange
    LIB_PLATF_ARCHITECTURE='ppc64le'
    LIB_PLATF_POWER_PLATFORM_BASE=$1
    OS_VERSION=$2
    local -r expected_rc=$3
    local -r label=$4
    bashunit::mock LIB_FUNC_IS_CLOUD_IBM 0

    #act
    local rc=0
    check_0005_os_hana_support_rhel_ibmpower || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0005_test_loaded:-}" ]] && return 0
    _0005_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0005_os_hana_support_rhel_ibmpower.check
    source "${PROGRAM_DIR}/../../lib/check/0005_os_hana_support_rhel_ibmpower.check"

}

function set_up() {

    # Reset mock variables
    LIB_PLATF_ARCHITECTURE=
    LIB_PLATF_POWER_PLATFORM_BASE=
    OS_VERSION=

}
