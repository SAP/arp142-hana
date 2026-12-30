#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

OS_VERSION=''
declare -i compare_version_rc=0
declare -i rpm_rc=0

LIB_FUNC_IS_SLES() { return 0; }
LIB_FUNC_NORMALIZE_RPMn() { :; }
LIB_FUNC_COMPARE_VERSIONS() { return "${compare_version_rc}"; }
rpm() { return "${rpm_rc}"; }

# Columns: rpm rc, compare versions rc, expected RC, label
function provider_7021_rpm_version() {
    bashunit::data_set 1 0 3 'rpm not installed'
    bashunit::data_set 0 1 0 'rpm version ok'
    bashunit::data_set 0 2 1 'rpm version too old'
}

# @data_provider provider_7021_rpm_version
function test_7021_rpm_version() {
    #arrange
    rpm_rc=$1
    compare_version_rc=$2
    OS_VERSION='15.5'
    local -r expected_rc=$3
    local -r label=$4

    #act
    local rc=0
    check_7021_ha_resource_agent_angi_sles || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_7021_test_loaded:-}" ]] && return 0
    _7021_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/7021_ha_resource_agent_angi_sles.check
    source "${PROGRAM_DIR}/../../lib/check/7021_ha_resource_agent_angi_sles.check"
}

function set_up() {
    OS_VERSION=''
    rpm_rc=0
    compare_version_rc=0
}
