#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

path_to_pacemaker_config=''
declare -i systemctl_rc=0
declare -i command_rc=0
declare cibadmin_output=''

LIB_FUNC_IS_SLES() { return 0; }
LIB_FUNC_IS_RHEL() { return 1; }
systemctl() { return "${systemctl_rc}"; }
cibadmin() { printf '%s\n' "${cibadmin_output}"; }
command() {
    if [[ "$1" == "-v" && "$2" == "cibadmin" ]]; then
        [[ "${command_rc}" -eq 0 ]] && echo "/bin/bash"
        return "${command_rc}"
    fi
    builtin command "$@"
}

function test_pacemaker_not_installed() {
    #arrange
    rm -f "${path_to_pacemaker_config}"

    #act
    local rc=0
    check_7018_pacemaker_attributes || rc=$?

    #assert
    assert_check_processed "${rc}" 'pacemaker not installed'
    assert_exit_code 3 'Expected RC=3 when pacemaker is not installed' "${rc}"
}

function test_pacemaker_not_active() {
    #arrange
    systemctl_rc=1

    #act
    local rc=0
    check_7018_pacemaker_attributes || rc=$?

    #assert
    assert_check_processed "${rc}" 'pacemaker not active'
    assert_exit_code 3 'Expected RC=3 when pacemaker is not active' "${rc}"
}

function test_cibadmin_not_installed() {
    #arrange
    command_rc=1

    #act
    local rc=0
    check_7018_pacemaker_attributes || rc=$?

    #assert
    assert_check_processed "${rc}" 'cibadmin not installed'
    assert_exit_code 3 'Expected RC=3 when cibadmin is missing' "${rc}"
}

# Columns: cibadmin output, expected RC, label
function provider_7018_attributes() {
    bashunit::data_set '<nvpair id="rsc-options-resource-stickiness" name="resource-stickiness" value="1000"/>
<nvpair id="rsc-options-migration-threshold" name="migration-threshold" value="5000"/>' 0 'attributes ok'
    bashunit::data_set '<nvpair id="rsc-options-resource-stickiness" name="resource-stickiness" value="100"/>
<nvpair id="rsc-options-migration-threshold" name="migration-threshold" value="5000"/>' 1 'attribute value wrong'
    bashunit::data_set '<rsc_defaults> </rsc_defaults>' 2 'attributes missing'
}

# @data_provider provider_7018_attributes
function test_7018_attributes() {
    #arrange
    cibadmin_output="$1"
    local -r expected_rc=$2
    local -r label=$3

    #act
    local rc=0
    check_7018_pacemaker_attributes || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_7018_test_loaded:-}" ]] && return 0
    _7018_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/7018_pacemaker_attributes.check
    source "${PROGRAM_DIR}/../../lib/check/7018_pacemaker_attributes.check"
}

function set_up() {
    path_to_pacemaker_config="${PROGRAM_DIR}/mock_pacemaker_config_7018"
    echo '' > "${path_to_pacemaker_config}"
    systemctl_rc=0
    command_rc=0
    cibadmin_output=''
}

function tear_down() {
    rm -f "${path_to_pacemaker_config}"
}
