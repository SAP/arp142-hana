#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

#mock PREREQUISITE functions
LIB_FUNC_IS_SLES() { [[ "${os_family}" == 'sles' ]] ; }
LIB_FUNC_IS_RHEL() { [[ "${os_family}" == 'rhel' ]] ; }
LIB_FUNC_NORMALIZE_RPMn() { : ; }

LIB_FUNC_COMPARE_VERSIONS() { return "${compare_version_rc}" ; }

rpm() {
    if [[ "$1" == "-q" && "$2" == "--quiet" ]]; then
        return "${rpm_installed_rc}"
    elif [[ "$1" == "-q" && "$2" == "--queryformat" ]]; then
        printf "%s\n" "${rpm_version_output}"
        return 0
    else
        return 1
    fi
}

systemctl() {
    if [[ "$1" == "is-enabled" && "$2" == "pacemaker" ]]; then
        return "${systemctl_enabled_rc}"
    elif [[ "$1" == "is-active" && "$2" == "pacemaker" ]]; then
        return "${systemctl_active_rc}"
    else
        return 1
    fi
}

os_family='sles'
OS_VERSION=''
declare -i compare_version_rc=0
declare -i rpm_installed_rc=0
declare -i systemctl_enabled_rc=0
declare -i systemctl_active_rc=0
declare rpm_version_output=''

# Columns: os_family, rpm_installed_rc, OS_VERSION, rpm version, compare_version_rc, enabled_rc, active_rc, expected RC, label
function provider_pacemaker_version() {
    bashunit::data_set sles 1 ''     ''                                          0 0 0 3 'pacemaker not installed'
    bashunit::data_set rhel 0 ''     ''                                          0 0 0 3 'RHEL not applicable'
    bashunit::data_set sles 0 '14.0' ''                                          0 1 1 3 'SLES version not handled'
    bashunit::data_set sles 0 '15.5' '2.1.5+20221208.a3f44794f-150500.99.99.1'   1 0 0 0 'sles 15.5 ok, enabled and active'
    bashunit::data_set sles 0 '15.6' '2.1.7+20231219.0f7f88312-150600.99.99.1'   1 1 1 0 'sles 15.6 ok, not used'
    bashunit::data_set sles 0 '15.7' '2.1.10+20250718.fdf796ebc8-150700.3.3.1'   0 0 1 0 'sles 15.7 ok, equal version'
    bashunit::data_set sles 0 '15.5' '2.1.5+20221208.a3f44794f-150500.6.20.1'    2 0 1 2 'sles 15.5 old, enabled'
    bashunit::data_set sles 0 '15.6' '2.1.7+20231219.0f7f88312-150600.6.10.1'    2 1 0 2 'sles 15.6 old, active'
    bashunit::data_set sles 0 '15.7' '2.1.10+20250718.fdf796ebc8-150700.3.2.1'   2 1 1 1 'sles 15.7 old, not used'
    bashunit::data_set sles 0 '15.5' '2.1.4+20220407.b2935090a-150500.6.15.1'    2 0 0 2 'sles 15.5 old, enabled and active'
}

# @data_provider provider_pacemaker_version
function test_pacemaker_version() {
    #arrange
    os_family=$1
    rpm_installed_rc=$2
    OS_VERSION=$3
    rpm_version_output=$4
    compare_version_rc=$5
    systemctl_enabled_rc=$6
    systemctl_active_rc=$7
    local -r expected_rc=$8
    local -r label=$9

    #act
    local rc=0
    check_7015_pacemaker_version || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_7015_test_loaded:-}" ]] && return 0
    _7015_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/7015_pacemaker_version.check
    source "${PROGRAM_DIR}/../../lib/check/7015_pacemaker_version.check"
}

function set_up() {
    os_family='sles'
    OS_VERSION=''
    compare_version_rc=0
    rpm_installed_rc=0
    systemctl_enabled_rc=0
    systemctl_active_rc=0
    rpm_version_output=''
}
