#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

#mock PREREQUISITE functions
LIB_FUNC_IS_SLES() { return 0 ; }
LIB_FUNC_NORMALIZE_RPM() { : ; }

LIB_FUNC_COMPARE_VERSIONS() { return "${compare_version_rc}" ; }
rpm() { return "${rpm_rc}" ; }
systemctl() { return "${isused_rc}" ; }

OS_VERSION=''
LIB_FUNC_NORMALIZE_RPM_RETURN=''
declare -i compare_version_rc=0
declare -i rpm_rc=0
declare -i isused_rc=0

# Columns: rpm_rc, OS_VERSION, compare_version_rc, isused_rc, expected RC, label
function provider_corosync_version() {
    bashunit::data_set 1 ''     0 0 3 'rpm not installed'
    bashunit::data_set 0 '11.4' 0 0 3 'OS not applicable'
    bashunit::data_set 0 '14.0' 0 0 3 'OS not listed'
    bashunit::data_set 0 '12.5' 1 0 0 'sles12 all, version ok'
    bashunit::data_set 0 '15.4' 1 0 0 'sles 15.4, version ok'
    bashunit::data_set 0 '15.4' 2 1 1 'version old but not used'
    bashunit::data_set 0 '15.4' 2 0 2 'version old and used'
}

# @data_provider provider_corosync_version
function test_corosync_version() {
    #arrange
    rpm_rc=$1
    OS_VERSION=$2
    compare_version_rc=$3
    isused_rc=$4
    local -r expected_rc=$5
    local -r label=$6

    #act
    local rc=0
    check_7010_corosync_version || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_7010_test_loaded:-}" ]] && return 0
    _7010_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/7010_corosync_version.check
    source "${PROGRAM_DIR}/../../lib/check/7010_corosync_version.check"
}

function set_up() {
    OS_VERSION=''
    rpm_rc=0
    compare_version_rc=0
    isused_rc=0
}
