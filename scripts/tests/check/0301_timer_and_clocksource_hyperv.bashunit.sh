#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
TEST_CURRENT_CLOCKSOURCE=''

# Mock functions
LIB_FUNC_IS_VIRT_MICROSOFT() { return 0 ; }


function test_hyperv_clocksource_warning() {

    #arrange
    TEST_CURRENT_CLOCKSOURCE='hyperv_clocksource_tsc_page'

    #act
    local rc=0
    check_0301_timer_and_clocksource_hyperv || rc=$?

    #assert
    assert_check_processed "${rc}" 'supported but non-preferred Hyper-V clocksource'
    assert_exit_code 1 'Expected RC=1 (warning) for supported but non-preferred Hyper-V clocksource' "${rc}"
}

function test_tsc_clocksource_ok() {

    #arrange
    TEST_CURRENT_CLOCKSOURCE='tsc'

    #act
    local rc=0
    check_0301_timer_and_clocksource_hyperv || rc=$?

    #assert
    assert_check_processed "${rc}" 'tsc clocksource'
    assert_exit_code 0 'Expected RC=0 (ok) for tsc clocksource' "${rc}"
}

function test_not_hyperv_skipped() {

    #arrange
    bashunit::mock LIB_FUNC_IS_VIRT_MICROSOFT 1
    TEST_CURRENT_CLOCKSOURCE='acpi_pm'

    #act
    local rc=0
    check_0301_timer_and_clocksource_hyperv || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-Hyper-V'
    assert_exit_code 3 'Expected RC=3 (skipped) for non-Hyper-V' "${rc}"
}

function test_wrong_clocksource() {

    #arrange
    TEST_CURRENT_CLOCKSOURCE='acpi_pm'

    #act
    local rc=0
    check_0301_timer_and_clocksource_hyperv || rc=$?

    #assert
    assert_check_processed "${rc}" 'wrong clocksource'
    assert_exit_code 2 'Expected RC=2 (error) for wrong clocksource' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0301_test_loaded:-}" ]] && return 0
    _0301_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0301_timer_and_clocksource_hyperv.check
    source "${PROGRAM_DIR}/../../lib/check/0301_timer_and_clocksource_hyperv.check"

}

function set_up() {

    # Reset mock variables
    TEST_CURRENT_CLOCKSOURCE=''

}
