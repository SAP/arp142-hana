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
TEST_RHEL4SAP=true

# Mock platform detection
LIB_FUNC_IS_RHEL() { return 0; }
LIB_FUNC_IS_RHEL4SAP() { [[ ${TEST_RHEL4SAP} == true ]]; }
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

function test_rhel_out_of_lifetime() {
    #arrange
    OS_VERSION='6.9'

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL out of lifetime'
    assert_exit_code 2 'RHEL 6.9 should be out of lifetime' "${rc}"
}

function test_rhel_not_supported() {
    #arrange
    OS_VERSION='7.8'

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'unsupported RHEL'
    assert_exit_code 2 'RHEL 7.8 should not be supported' "${rc}"
}

function test_rhel_supported() {
    #arrange
    OS_VERSION='9.2'

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'supported RHEL'
    assert_exit_code 0 'RHEL 9.2 E4S should be supported on the fixed date' "${rc}"
}

function test_rhel_general_support_expired() {
    #arrange
    OS_VERSION='9.2'
    TEST_RHEL4SAP=false

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'expired general support'
    assert_exit_code 1 'Expired general support should return a warning' "${rc}"
}

function test_rhel_general_support_active() {
    #arrange
    OS_VERSION='10.2'
    TEST_TODAY='20260101'
    TEST_RHEL4SAP=false

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'active general support'
    assert_exit_code 0 'Active general support should pass' "${rc}"
}

function test_rhel_e4s_expired() {
    #arrange
    OS_VERSION='9.2'
    TEST_TODAY='20270601'

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'expired E4S'
    assert_exit_code 2 'Expired E4S should return an error' "${rc}"
}

function test_rhel_not_handled() {
    #arrange
    OS_VERSION='9.9'

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'unhandled RHEL'
    assert_exit_code 2 'RHEL 9.9 should not be handled' "${rc}"
}

function test_rhel10_supported() {
    #arrange
    OS_VERSION='10.0'

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 10.0'
    assert_exit_code 0 'RHEL 10.0 E4S should be supported' "${rc}"
}

function test_rhel102_supported() {
    #arrange
    OS_VERSION='10.2'

    #act
    local rc=0
    check_0001_os_support_rhel || rc=$?

    #assert
    assert_check_processed "${rc}" 'RHEL 10.2'
    assert_exit_code 0 'RHEL 10.2 E4S should be supported' "${rc}"
}

function test_rhel_support_table_rows_are_valid() {
    local test_dir="${BASH_SOURCE[0]%/*}"
    [[ "${test_dir}" == "${BASH_SOURCE[0]}" ]] && test_dir='.'
    local table_file="${test_dir}/../../lib/check/0001_os_support_rhel.check"
    local line
    local entry
    local release
    local general_end
    local e4s_end
    local extra
    local in_table=false
    local -i row_count=0

    while IFS= read -r line; do
        if [[ ${line} == *"local -ar _rhel_all=(" ]]; then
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
                IFS='|' read -r release general_end e4s_end extra <<< "${entry}"
                release=$(LIB_FUNC_TRIM "${release}")
                general_end=$(LIB_FUNC_TRIM "${general_end}")
                e4s_end=$(LIB_FUNC_TRIM "${e4s_end}")
                row_count+=1

                assert_not_equals '' "${release}" "RHEL row ${row_count} must have a release"
                assert_not_equals '' "${general_end}" "RHEL row ${row_count} must have a general support end"
                assert_not_equals '' "${e4s_end}" "RHEL row ${row_count} must have an E4S end"
                assert_equals '' "${extra}" "RHEL row ${row_count} must have exactly three fields"
                ;;
        esac
    done < "${table_file}"

    assert_not_equals 0 "${row_count}" 'RHEL support table must contain rows'
}

function set_up_before_script() {
    set +eE

    [[ -n "${_0001_test_loaded:-}" ]] && return 0
    _0001_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../../lib/check/0001_os_support_rhel.check
    source "${PROGRAM_DIR}/../../lib/check/0001_os_support_rhel.check"
}

function set_up() {
    OS_VERSION=''
    TEST_TODAY='20261225'
    TEST_RHEL4SAP=true
}
