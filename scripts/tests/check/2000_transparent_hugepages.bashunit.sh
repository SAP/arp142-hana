#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Columns: SLES mock RC, RHEL mock RC, OS version, THP setting, expected RC, label
function provider_thp_settings() {
    bashunit::data_set 0 1 '15.5' 'always [madvise] never' 0 'SLES 15.5 madvise'
    bashunit::data_set 0 1 '15.5' 'always madvise [never]' 1 'SLES 15.5 never warning'
    bashunit::data_set 0 1 '15.5' '[always] madvise never' 2 'SLES 15.5 always error'
    bashunit::data_set 0 1 '12.5' 'always madvise [never]' 0 'SLES 12.5 never'
    bashunit::data_set 0 1 '12.5' 'always [madvise] never' 2 'SLES 12.5 madvise error'
    bashunit::data_set 0 1 '15.4' 'always madvise [never]' 0 'SLES 15.4 never'
    bashunit::data_set 1 0 '9.2' 'always [madvise] never' 0 'RHEL 9.2 madvise'
    bashunit::data_set 1 0 '9.2' 'always madvise [never]' 1 'RHEL 9.2 never warning'
    bashunit::data_set 1 0 '8.8' 'always madvise [never]' 0 'RHEL 8.8 never'
    bashunit::data_set 1 0 '8.8' 'always [madvise] never' 2 'RHEL 8.8 madvise error'
    bashunit::data_set 1 0 '9.1' 'always madvise [never]' 0 'RHEL 9.1 never'
}

# @data_provider provider_thp_settings
function test_thp_settings() {
    bashunit::mock LIB_FUNC_IS_SLES "$1"
    bashunit::mock LIB_FUNC_IS_RHEL "$2"
    OS_VERSION=$3
    printf '%s\n' "$4" > "${_mock_dir}/sys/kernel/mm/transparent_hugepage/enabled"
    local -r expected_rc=$5
    local -r label=$6

    local rc=0
    check_2000_transparent_hugepages || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_thp_not_configurable() {
    rm -f "${_mock_dir}/sys/kernel/mm/transparent_hugepage/enabled"

    local rc=0
    check_2000_transparent_hugepages || rc=$?

    assert_check_processed "${rc}" 'THP not configurable'
    assert_exit_code 3 'Expected RC=3 (skipped) when THP not configurable' "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_2000_test_loaded:-}" ]] && return 0
    _2000_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2000_transparent_hugepages.check
    source "${PROGRAM_DIR}/../../lib/check/2000_transparent_hugepages.check"

    local _func_def
    local _real_path='/sys/kernel/mm/transparent_hugepage'
    local _mock_path="${PROGRAM_DIR}/mock_2000_transparent_hugepages/sys/kernel/mm/transparent_hugepage"
    _func_def=$(declare -f check_2000_transparent_hugepages)
    _func_def=${_func_def//$_real_path/$_mock_path}
    eval "${_func_def}"
}

function set_up() {
    OS_VERSION=''
    _mock_dir="${PROGRAM_DIR}/mock_2000_transparent_hugepages"
    mkdir -p "${_mock_dir}/sys/kernel/mm/transparent_hugepage"
    printf '%s\n' 'always [madvise] never' > "${_mock_dir}/sys/kernel/mm/transparent_hugepage/enabled"

    bashunit::mock LIB_FUNC_IS_SLES 1
    bashunit::mock LIB_FUNC_IS_RHEL 1
    bashunit::mock LIB_FUNC_TRIM_LEFT <<< '0'
    bashunit::mock grep <<< 'nr_anon_transparent_hugepages 0'
}

function tear_down() {
    if [[ -n "${_mock_dir}" ]] && [[ -d "${_mock_dir}" ]]; then
        rm -rf "${_mock_dir}"
    fi
}
