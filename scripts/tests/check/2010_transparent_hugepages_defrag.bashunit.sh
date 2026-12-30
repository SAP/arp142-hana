#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

_mock_dir=''
OS_VERSION=''
OS_LEVEL=''

function create_thp_fixture() {
    local enabled=$1
    local defrag=$2
    local khugepaged=$3
    local base="${_mock_dir}/sys/kernel/mm/transparent_hugepage"

    if [[ "${enabled}" != '__missing__' ]]; then
        mkdir -p "${base}"
        printf '%s\n' "${enabled}" > "${base}/enabled"
    fi
    if [[ "${defrag}" != '__missing__' ]]; then
        mkdir -p "${base}"
        printf '%s\n' "${defrag}" > "${base}/defrag"
    fi
    if [[ "${khugepaged}" != '__missing__' ]]; then
        mkdir -p "${base}/khugepaged"
        printf '%s\n' "${khugepaged}" > "${base}/khugepaged/defrag"
    fi
}

function provider_thp_defrag() {
    bashunit::data_set '__missing__' '__missing__' '__missing__' 3 'THP defrag not configurable'
    bashunit::data_set 'always madvise [never]' '[always] defer defer+madvise madvise never' '1' 3 'THP disabled'
    bashunit::data_set 'always [madvise] never' 'always defer defer+madvise madvise [never]' '0' 0 'all parameters correct'
    bashunit::data_set 'always [madvise] never' '[always] defer defer+madvise madvise never' '0' 2 'THP defrag always'
    bashunit::data_set 'always [madvise] never' 'always defer defer+madvise [madvise] never' '0' 2 'THP defrag madvise'
    bashunit::data_set 'always [madvise] never' 'always defer defer+madvise madvise [never]' '1' 2 'khugepaged defrag 1'
    bashunit::data_set 'always [madvise] never' '[always] defer defer+madvise madvise never' '1' 2 'both parameters wrong'
    bashunit::data_set 'always [madvise] never' 'always defer defer+madvise madvise [never]' '__missing__' 0 'khugepaged unavailable'
}

# @data_provider provider_thp_defrag
function test_thp_defrag_configuration() {
    create_thp_fixture "$1" "$2" "$3"
    local -r expected_rc=$4
    local -r label=$5

    local rc=0
    check_2010_transparent_hugepages_defrag || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function provider_sles_thp_defrag() {
    bashunit::data_set '15.5' '5.14.21-150500.55.136.1-default' 2 0 'always [madvise] never' 'always defer defer+madvise [madvise] never' '1' 0 'SLES 15.5 fixed kernel defaults'
    bashunit::data_set '15.6' '6.4.0-150600.23.90.1-default' 2 1 'always [madvise] never' 'always defer defer+madvise [madvise] never' '1' 0 'SLES 15.6 newer kernel defaults'
    bashunit::data_set '15.5' '5.14.21-150500.55.136.1-default' 2 0 'always [madvise] never' '[always] defer defer+madvise madvise never' '1' 2 'SLES fixed kernel defrag always'
    bashunit::data_set '15.5' '5.14.21-150500.55.136.1-default' 2 0 'always [madvise] never' 'always defer defer+madvise madvise [never]' '0' 2 'SLES fixed kernel old recommendation'
    bashunit::data_set '15.5' '5.14.21-150500.55.100.1-default' 2 2 'always [madvise] never' '[always] defer defer+madvise madvise never' '1' 2 'SLES 15.5 old kernel wrong defrag'
    bashunit::data_set '15.7' '6.4.0-150700.53.31.1-default' 2 0 'always [madvise] never' 'always defer defer+madvise [madvise] never' '1' 0 'SLES 15.7 fixed kernel defaults'
    bashunit::data_set '15.4' '5.14.21-150400.24.100.1-default' 2 2 'always [madvise] never' '[always] defer defer+madvise madvise never' '1' 2 'SLES unknown version checks defrag'
    bashunit::data_set '15.5' '5.14.21-150500.55.100.1-default' 2 2 'always [madvise] never' 'always defer defer+madvise madvise [never]' '0' 0 'SLES 15.5 old kernel correct defrag'
    bashunit::data_set '15.8' '6.4.0-150800.10.1.1-default' 0 0 'always [madvise] never' 'always defer defer+madvise [madvise] never' '1' 0 'SLES 15.8 defaults'
    bashunit::data_set '16.0' '6.6.0-160000.1.1-default' 1 1 'always [madvise] never' 'always defer defer+madvise [madvise] never' '1' 0 'SLES 16 defaults'
    bashunit::data_set '15.8' '6.4.0-150800.10.1.1-default' 0 0 'always [madvise] never' '[always] defer defer+madvise madvise never' '1' 2 'SLES 15.8 wrong defrag'
}

# @data_provider provider_sles_thp_defrag
function test_sles_thp_defrag_configuration() {
    OS_VERSION=$1
    OS_LEVEL=$2
    bashunit::mock LIB_FUNC_IS_SLES 0
    bashunit::mock LIB_FUNC_IS_RHEL 1
    bashunit::mock_sequence LIB_FUNC_COMPARE_VERSIONS "$3" "$4"
    create_thp_fixture "$5" "$6" "$7"
    local -r expected_rc=$8
    local -r label=$9

    local rc=0
    check_2010_transparent_hugepages_defrag || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function provider_rhel_thp_defrag() {
    bashunit::data_set '9.7' '5.14.0-570.40.1.el9_7' 2 2 'always [madvise] never' 'always defer defer+madvise madvise [never]' '0' 0 'RHEL 9.7 old recommendation'
    bashunit::data_set '9.6' '5.14.0-570.127.1.el9_6' 2 0 'always [madvise] never' 'always defer defer+madvise [madvise] never' '1' 0 'RHEL 9.6 fixed kernel recommendation'
    bashunit::data_set '9.6' '5.14.0-570.120.1.el9_6' 2 2 'always [madvise] never' 'always defer defer+madvise madvise [never]' '0' 0 'RHEL 9.6 old kernel recommendation'
    bashunit::data_set '9.8' '5.14.0-687.13.1.el9_8' 0 0 'always [madvise] never' 'always defer defer+madvise [madvise] never' '1' 0 'RHEL 9.8 fixed recommendation'
    bashunit::data_set '10.2' '6.12.0-55.5.1.el10_2' 2 2 'always [madvise] never' 'always defer defer+madvise madvise [never]' '0' 0 'RHEL 10.2 old recommendation'
    bashunit::data_set '10.3' '6.12.0-55.9.1.el10_3' 0 0 'always [madvise] never' 'always defer defer+madvise [madvise] never' '1' 0 'RHEL 10.3 fixed recommendation'
}

# @data_provider provider_rhel_thp_defrag
function test_rhel_thp_defrag_configuration() {
    OS_VERSION=$1
    OS_LEVEL=$2
    bashunit::mock LIB_FUNC_IS_SLES 1
    bashunit::mock LIB_FUNC_IS_RHEL 0
    bashunit::mock_sequence LIB_FUNC_COMPARE_VERSIONS "$3" "$4"
    create_thp_fixture "$5" "$6" "$7"
    local -r expected_rc=$8
    local -r label=$9

    local rc=0
    check_2010_transparent_hugepages_defrag || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_2010_test_loaded:-}" ]] && return 0
    _2010_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/2010_transparent_hugepages_defrag.check
    source "${PROGRAM_DIR}/../../lib/check/2010_transparent_hugepages_defrag.check"
}

function set_up() {
    _mock_dir="${PROGRAM_DIR}/mock_thp_2010"
    rm -rf "${_mock_dir}"
    mkdir -p "${_mock_dir}"

    OS_VERSION=''
    OS_LEVEL=''
    bashunit::mock LIB_FUNC_IS_SLES 1
    bashunit::mock LIB_FUNC_IS_RHEL 1
    bashunit::mock LIB_FUNC_NORMALIZE_KERNELn 0
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 0

    local _func_def
    local _orig_path='/sys/kernel/mm/transparent_hugepage'
    local _mock_path="${_mock_dir}/sys/kernel/mm/transparent_hugepage"
    _func_def=$(declare -f check_2010_transparent_hugepages_defrag)
    _func_def=${_func_def//$_orig_path/$_mock_path}
    eval "${_func_def}"
}

function tear_down() {
    if [[ -n "${_mock_dir}" ]] && [[ -d "${_mock_dir}" ]]; then
        rm -rf "${_mock_dir}"
    fi
    _mock_dir=''
    source "${PROGRAM_DIR}/../../lib/check/2010_transparent_hugepages_defrag.check"
}
