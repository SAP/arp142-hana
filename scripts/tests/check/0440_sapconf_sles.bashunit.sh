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


function test_sapconf_not_installed() {

    #arrange
    bashunit::mock rpm 1

    #act
    local rc=0
    check_0440_sapconf_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'sapconf not installed'
    assert_exit_code 3 'Expected RC=3 (skipped) for sapconf not installed' "${rc}"
}

function test_not_sles_skip() {

    #arrange
    bashunit::mock LIB_FUNC_IS_SLES 1

    #act
    local rc=0
    check_0440_sapconf_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'distribution is not SLES'
    assert_exit_code 3 'Expected RC=3 (skipped) when distribution is not SLES' "${rc}"
}

function test_sapconf_ok() {

    #arrange
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 1

    #act
    local rc=0
    check_0440_sapconf_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'sapconf ok'
    assert_exit_code 0 'Expected RC=0 (ok) for sapconf ok' "${rc}"
}

function test_sapconf_equal_version_ok() {

    #act
    local rc=0
    check_0440_sapconf_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'sapconf equal version'
    assert_exit_code 0 'Expected RC=0 (ok) for sapconf equal version' "${rc}"
}

function test_sapconf_old_but_not_used() {

    #arrange
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2
    bashunit::mock systemctl 1

    #act
    local rc=0
    check_0440_sapconf_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'sapconf old but not used'
    assert_exit_code 1 'Expected RC=1 (warning) for sapconf old but not used' "${rc}"
}

function test_sapconf_old_and_used() {

    #arrange
    bashunit::mock LIB_FUNC_COMPARE_VERSIONS 2

    #act
    local rc=0
    check_0440_sapconf_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'sapconf old and used'
    assert_exit_code 2 'Expected RC=2 (error) for sapconf old and used' "${rc}"
}

function test_unsupported_sles_release_warning() {

    #arrange
    OS_VERSION='11.4'

    #act
    local rc=0
    check_0440_sapconf_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'unsupported SLES release'
    assert_exit_code 1 'Expected RC=1 (warning) for unsupported SLES release' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0440_test_loaded:-}" ]] && return 0
    _0440_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0440_sapconf_sles.check
    source "${PROGRAM_DIR}/../../lib/check/0440_sapconf_sles.check"

}

function set_up() {

    # Reset mock variables
    OS_VERSION='15.4'

}
