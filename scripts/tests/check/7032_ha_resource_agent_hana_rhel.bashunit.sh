#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

OS_VERSION=''
LIB_FUNC_NORMALIZE_RPMn() {
    local variable_name=$1
    printf -v "${variable_name}" '%s' "${!variable_name}"
}

# Columns: RHEL status, package status, OS version, comparison result, expected RC, label
function provider_ha_resource_agent_hana_rhel() {
    bashunit::data_set 1 0 ''     0 3 'not RHEL'
    bashunit::data_set 0 1 ''     0 3 'package not installed'
    bashunit::data_set 0 0 '8.10' 0 1 'unsupported OS release'
    bashunit::data_set 0 0 '9.4'  1 0 'package version accepted'
    bashunit::data_set 0 0 '9.6'  2 1 'package version too old'
    bashunit::data_set 0 0 '10.0' 0 0 'RHEL 10.0'
    bashunit::data_set 0 0 '10.2' 0 0 'RHEL 10.2'
    bashunit::data_set 0 0 '9.8'  1 0 'RHEL 9.8'
}

# @data_provider provider_ha_resource_agent_hana_rhel
function test_ha_resource_agent_hana_rhel() {
    #arrange
    local -r rhel_rc=$1
    local -r rpm_rc=$2
    OS_VERSION=$3
    local -r compare_rc=$4
    local -r expected_rc=$5
    local -r label=$6

    bashunit::mock LIB_FUNC_IS_RHEL "${rhel_rc}"
    if [[ ${rpm_rc} -eq 0 ]]; then
        bashunit::mock rpm <<< '1.3.3-0'
    else
        bashunit::mock rpm "${rpm_rc}"
    fi
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS "${compare_rc}"

    #act
    local rc=0
    check_7032_ha_resource_agent_hana_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_7032_test_loaded:-}" ]] && return 0
    _7032_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/7032_ha_resource_agent_hana_rhel.check
    source "${PROGRAM_DIR}/../../lib/check/7032_ha_resource_agent_hana_rhel.check"
}

function set_up() {
    OS_VERSION=''
}
