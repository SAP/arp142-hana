#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
TEST_CURRENT_CLOCKSOURCE=''
TEST_AVAILABLE_CLOCKSOURCE=''

grep() {
    #we fake <(grep -e '^flags' -m1 /proc/cpuinfo |
            #  grep -E -e 'constant_tsc|nonstop_tsc|rdtscp' -o)
    case "$*" in
        '-e ^flags'* )  : ;;

        '-E -e constant_tsc'* )
                        : ;;

        *)              command grep "$@" ;; # bashunit requires grep
    esac
}


function test_correct_clocksource() {

    #arrange
    TEST_CURRENT_CLOCKSOURCE='kvm-clock'
    TEST_AVAILABLE_CLOCKSOURCE='tsc kvm-clock'

    #act
    local rc=0
    check_0300_timer_and_clocksource_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'correct clocksource'
    assert_exit_code 0 'Expected RC=0 (ok) for correct clocksource' "${rc}"
}

function test_all_cpu_flags_available_and_wrong_clocksource() {

    #arrange
    TEST_CURRENT_CLOCKSOURCE='xen'
    TEST_AVAILABLE_CLOCKSOURCE='kvm-clock tsc'

    #act
    local rc=0
    check_0300_timer_and_clocksource_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'wrong clocksource'
    assert_exit_code 2 'Expected RC=2 (error) for wrong clocksource' "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0300_gcp_test_loaded:-}" ]] && return 0
    _0300_gcp_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0300_timer_and_clocksource_intel.check
    source "${PROGRAM_DIR}/../../lib/check/0300_timer_and_clocksource_intel.check"

}

function set_up() {

    # Reset mock variables
    TEST_CURRENT_CLOCKSOURCE=''
    TEST_AVAILABLE_CLOCKSOURCE=''

    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_VIRT_MICROSOFT 1
    bashunit::mock LIB_FUNC_IS_CLOUD_GOOGLE 0
    bashunit::mock LIB_FUNC_IS_CLOUD_AMAZON 1
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 0

}
