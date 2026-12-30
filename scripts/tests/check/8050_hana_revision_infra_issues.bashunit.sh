#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

#mock PREREQUISITE functions
LIB_FUNC_IS_INTEL() { return 0 ; }

function LIB_FUNC_COMPARE_VERSIONS {

    logTrace "<${BASH_SOURCE[0]}:${FUNCNAME[*]}>"

    local -i _retval=0
    local version1
    local version2
    version1="$1"
    version2="$2"

    version1=${version1//\-/\.}
    version2=${version2//\-/\.}

    if [[ "${version1}" == "${version2}" ]]; then
        _retval=0
    else
        local IFS=.
        local -a ver1
        local -a ver2
        read -r -a ver1 <<< "${version1}"
        read -r -a ver2 <<< "${version2}"

        local -i i
        for ((i=0; i<${#ver2[@]}; i++)); do
            [[ -z ${ver1[i]:-} ]] && ver1[i]=0
        done

        for ((i=0; i<${#ver1[@]}; i++)); do
            [[ -z ${ver2[i]:-} ]] && ver2[i]=0

            if ((10#${ver1[i]} > 10#${ver2[i]})); then
                _retval=1
                break
            fi
            if ((10#${ver1[i]} < 10#${ver2[i]})); then
                _retval=2
                break
            fi
        done
    fi

    return ${_retval}
}

# get a value from the associative array
function GET_HANA_ARRAY_KV {

    local array_name="$1"
    local key="$2"

    if __assoc_array_key_exists "${array_name}" "${key}" ; then
        # shellcheck disable=SC1087
        eval "echo \${$array_name[\"$key\"]}"
    else
        echo 'n/a'
    fi
}

__assoc_array_key_exists() { return 0 ; }

declare -ag HANA_SIDS=()

# Columns: expected RC, label, releases of up to three instances (HA1..HA3)
function provider_hana_releases() {
    bashunit::data_set 3 'no HANA found'
    bashunit::data_set 0 'release not affected' '2.00.060.00'
    bashunit::data_set 1 'one release affected' '2.00.059.06'
    bashunit::data_set 1 'two instances, both affected' '2.00.059.06' '2.00.064.00'
    bashunit::data_set 1 'three instances, all affected' '2.00.059.06' '2.00.067.03' '2.00.079.00'
}

# @data_provider provider_hana_releases
function test_hana_revision_infra_issues() {

    #arrange
    local -r expected_rc=$1
    local -r label=$2
    shift 2

    local -i idx=0
    local sid
    for release in "$@"; do
        idx+=1
        sid="HA${idx}"
        HANA_SIDS+=("${sid}")
        declare -gA "HANA_${sid}"
        local -n _sid_array="HANA_${sid}"
        # shellcheck disable=SC2034
        _sid_array[release]="${release}"
        unset -n _sid_array
    done

    #act
    local rc=0
    check_8050_hana_revision_infra_issues || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_8050_test_loaded:-}" ]] && return 0
    _8050_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/8050_hana_revision_infra_issues.check
    source "${PROGRAM_DIR}/../../lib/check/8050_hana_revision_infra_issues.check"
}

function set_up() {
    HANA_SIDS=()
}
