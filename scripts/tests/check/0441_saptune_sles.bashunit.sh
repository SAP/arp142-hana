#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
OS_VERSION='15.4'

# Mock functions
LIB_FUNC_IS_SLES() { return 0 ; }
LIB_FUNC_NORMALIZE_RPMn() { : ; }
LIB_FUNC_COMPARE_VERSIONS() { return 0 ; }
rpm() { return 0 ; }
systemctl() { return 0 ; }

grep() {
    case "$*" in
        '-qs saptune'*)     return 0 ;;

        *)                  command grep "$@" ;; # bashunit requires grep
    esac
}

function test_saptune_not_installed() {

    #arrange
    bashunit::mock rpm 1

    #act
    local rc=0
    check_0441_saptune_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'saptune not installed'
    assert_exit_code 3 'Expected RC=3 (skipped) for saptune not installed' "${rc}"
}

function test_saptune_ok() {

    #arrange
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 1

    #act
    local rc=0
    check_0441_saptune_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'saptune ok'
    assert_exit_code 0 'Expected RC=0 (ok) for saptune ok' "${rc}"
}

function test_saptuneV3_old_but_not_used() {

    #arrange
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2
    bashunit::mock systemctl 1
    grep() {
        case "$*" in
            '-qs saptune'*) return 1 ;;
            *) command grep "$@" ;;
        esac
    }

    #act
    local rc=0
    check_0441_saptune_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'saptune V3 old but not used'
    assert_exit_code 1 'Expected RC=1 (warning) for saptune V3 old but not used' "${rc}"
}

function test_saptuneV_3old_and_used() {

    #arrange
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2

    #act
    local rc=0
    check_0441_saptune_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'saptune V3 old and used'
    assert_exit_code 2 'Expected RC=2 (error) for saptune V3 old and used' "${rc}"
}

function test_saptuneV2_old_but_not_used() {

    #arrange
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2
    bashunit::mock systemctl 1
    grep() {
        case "$*" in
            '-qs saptune'*) return 1 ;;
            *) command grep "$@" ;;
        esac
    }

    #act
    local rc=0
    check_0441_saptune_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'saptune V2 old but not used'
    assert_exit_code 1 'Expected RC=1 (warning) for saptune V2 old but not used' "${rc}"
}

function test_saptuneV2_old_and_used() {

    #arrange
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2

    #act
    local rc=0
    check_0441_saptune_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'saptune V2 old and used'
    assert_exit_code 2 'Expected RC=2 (error) for saptune V2 old and used' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0441_test_loaded:-}" ]] && return 0
    _0441_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0441_saptune_sles.check
    source "${PROGRAM_DIR}/../../lib/check/0441_saptune_sles.check"

}

function set_up() {

    # Reset mock variables
    OS_VERSION='15.4'

}
