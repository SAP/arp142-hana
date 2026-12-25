#!/usr/bin/env bash
# shellcheck disable=SC2329
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Test inputs
OS_VERSION=''
TEST_TODAY=''
TEST_LTSS_ACTIVE=false
TEST_SLES4SAP=true

# Mock platform detection
LIB_FUNC_IS_SLES() { return 0; }
LIB_FUNC_IS_SLES4SAP() { [[ ${TEST_SLES4SAP} == true ]]; }
LIB_FUNC_TRIM() {
    local value="$1"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    printf '%s' "${value}"
}

assert_check_processed() {
    local rc=$1
    local context="${2:-}"
    assert_not_equals 99 "${rc}" "Check must be processed${context:+ in }${context}"
}

function test_sles_out_of_lifetime() {
    #arrange
    OS_VERSION='11.4'

    #act
    local rc=0
    check_0000_os_support_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'SLES out of lifetime'
    assert_exit_code 2 'SLES 11.4 should be out of lifetime' "${rc}"
}

function test_sles_not_supported() {
    #arrange
    OS_VERSION='14.0'

    #act
    local rc=0
    check_0000_os_support_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'unsupported SLES'
    assert_exit_code 2 'SLES 14.0 should not be supported' "${rc}"
}

function test_sles_supported() {
    #arrange
    OS_VERSION='15.5'

    #act
    local rc=0
    check_0000_os_support_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'supported SLES'
    assert_exit_code 0 'SLES 15.5 should be supported on the fixed test date' "${rc}"
}

function test_sles_general_support_expired() {
    #arrange
    OS_VERSION='15.5'
    TEST_TODAY='20261225'
    TEST_SLES4SAP=false

    #act
    local rc=0
    check_0000_os_support_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'expired general support'
    assert_exit_code 1 'Expired general support should return a warning' "${rc}"
}

function test_sles_in_ltss() {
    #arrange
    OS_VERSION='15.5'
    TEST_TODAY='20261225'
    TEST_LTSS_ACTIVE=true
    TEST_SLES4SAP=false

    #act
    local rc=0
    check_0000_os_support_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'active LTSS'
    assert_exit_code 0 'SLES in active LTSS should be supported' "${rc}"
}

function test_sles_ltss_expired() {
    #arrange
    OS_VERSION='15.5'
    TEST_TODAY='20280101'
    TEST_LTSS_ACTIVE=true
    TEST_SLES4SAP=false

    #act
    local rc=0
    check_0000_os_support_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'expired LTSS'
    assert_exit_code 2 'Expired LTSS should return an error' "${rc}"
}

function test_sles_not_handled() {
    #arrange
    OS_VERSION='15.9'

    #act
    local rc=0
    check_0000_os_support_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'unhandled SLES'
    assert_exit_code 2 'SLES 15.9 should not be handled' "${rc}"
}

function test_sles_support_table_rows_are_valid() {
    local test_dir="${BASH_SOURCE[0]%/*}"
    [[ "${test_dir}" == "${BASH_SOURCE[0]}" ]] && test_dir='.'
    local table_file="${test_dir}/../../lib/check/0000_os_support_sles.check"
    local line
    local entry
    local release
    local general_end
    local espos_end
    local ltss_end
    local extra
    local in_table=false
    local -i row_count=0

    while IFS= read -r line; do
        if [[ ${line} == *"local -ar _sles_all=(" ]]; then
            in_table=true
            continue
        fi
        [[ ${in_table} == true ]] || continue

        line="${line#"${line%%[![:space:]]*}"}"
        [[ ${line} == ')' ]] && break

        case "${line}" in
            \'*\')
                entry="${line#\'}"
                entry="${entry%\'}"
                IFS='|' read -r release general_end espos_end ltss_end extra <<< "${entry}"
                release=$(LIB_FUNC_TRIM "${release}")
                general_end=$(LIB_FUNC_TRIM "${general_end}")
                espos_end=$(LIB_FUNC_TRIM "${espos_end}")
                ltss_end=$(LIB_FUNC_TRIM "${ltss_end}")
                row_count+=1

                assert_not_equals '' "${release}" "SLES row ${row_count} must have a release"
                assert_not_equals '' "${general_end}" "SLES row ${row_count} must have a general support end"
                assert_not_equals '' "${espos_end}" "SLES row ${row_count} must have an ESPOS end"
                assert_not_equals '' "${ltss_end}" "SLES row ${row_count} must have an LTSS end"
                assert_equals '' "${extra}" "SLES row ${row_count} must have exactly four fields"
                ;;
        esac
    done < "${table_file}"

    assert_not_equals 0 "${row_count}" 'SLES support table must contain rows'
}

function set_up_before_script() {
    set +eE

    [[ -n "${_0000_test_loaded:-}" ]] && return 0
    _0000_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../../lib/check/0000_os_support_sles.check
    source "${PROGRAM_DIR}/../../lib/check/0000_os_support_sles.check"
}

function set_up() {
    OS_VERSION=''
    TEST_TODAY='20261225'
    TEST_LTSS_ACTIVE=false
    TEST_SLES4SAP=true

    LIB_FUNC_IS_SLES() { return 0; }
    LIB_FUNC_IS_SLES4SAP() { [[ ${TEST_SLES4SAP} == true ]]; }
}
