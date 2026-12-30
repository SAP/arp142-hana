#!/usr/bin/env bash
# bashunit: no-parallel-tests

set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
cpu_flags=()
TEST_CURRENT_CLOCKSOURCE=''
TEST_AVAILABLE_CLOCKSOURCE=''

# Mock functions
LIB_FUNC_IS_INTEL() { return 0 ; }
LIB_FUNC_IS_VIRT_MICROSOFT() { return 1 ; }
LIB_FUNC_IS_CLOUD_GOOGLE() { return 1 ; }
LIB_FUNC_IS_CLOUD_AMAZON() { return 1 ; }
LIB_FUNC_IS_VIRT_KVM() { return 1 ; }

grep() {
    #we fake <(grep -e '^flags' -m1 /proc/cpuinfo |
            #  grep -E -e 'constant_tsc|nonstop_tsc|rdtscp' -o)
    case "$*" in
        '-e ^flags'* )  : ;;

        '-E -e constant_tsc'* )
                        printf "%s\n" "${cpu_flags[@]}" ;;

        *)              command grep "$@" ;; # bashunit requires grep
    esac
}


function provider_cpu_flags_and_clocksource() {
    # Columns: CPU flags, current clocksource, available clocksources, expected RC, label
    bashunit::data_set 'constant_tsc nonstop_tsc rdtscp' 'tsc'       'tsc'            0 'all flags and correct clocksource'
    bashunit::data_set 'constant_tsc nonstop_tsc rdtscp' 'kvm-clock' 'kvm-clock tsc' 2 'wrong clocksource'
    bashunit::data_set 'constant_tsc nonstop_tsc'         'tsc'       'tsc'            1 'missing rdtscp'
    bashunit::data_set 'constant_tsc nonstop_tsc'         'kvm-clock' 'kvm-clock tsc' 2 'missing rdtscp and wrong clocksource'
    bashunit::data_set 'nonstop_tsc rdtscp'                'tsc'       'tsc'            1 'missing constant_tsc'
    bashunit::data_set 'constant_tsc rdtscp'               'tsc'       'tsc'            1 'missing nonstop_tsc'
    bashunit::data_set 'constant_tsc nonstop_tsc rdtscp' 'tsc'       'acpi_pm hpet'   1 'tsc not in available_clocksource'
}

# @data_provider provider_cpu_flags_and_clocksource
function test_cpu_flags_and_clocksource() {

    #arrange
    local -r flags=$1
    TEST_CURRENT_CLOCKSOURCE=$2
    TEST_AVAILABLE_CLOCKSOURCE=$3
    local -r expected_rc=$4
    local -r label=$5
    IFS=' ' read -r -a cpu_flags <<< "${flags}"

    #act
    local rc=0
    check_0300_timer_and_clocksource_intel || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_0300_intel_test_loaded:-}" ]] && return 0
    _0300_intel_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0300_timer_and_clocksource_intel.check
    source "${PROGRAM_DIR}/../../lib/check/0300_timer_and_clocksource_intel.check"

}

function test_not_intel_skipped() {

    #arrange
    bashunit::mock LIB_FUNC_IS_INTEL 1
    TEST_CURRENT_CLOCKSOURCE='tsc'
    TEST_AVAILABLE_CLOCKSOURCE='tsc'

    #act
    local rc=0
    check_0300_timer_and_clocksource_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-Intel'
    assert_exit_code 3 'Expected RC=3 (skipped) for non-Intel' "${rc}"
}

function test_hyperv_skipped() {

    #arrange
    bashunit::mock LIB_FUNC_IS_VIRT_MICROSOFT 0
    TEST_CURRENT_CLOCKSOURCE='tsc'
    TEST_AVAILABLE_CLOCKSOURCE='tsc'

    #act
    local rc=0
    check_0300_timer_and_clocksource_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'Hyper-V'
    assert_exit_code 3 'Expected RC=3 (skipped) for Hyper-V' "${rc}"
}

function provider_gcp_kvm_clocksource() {
    # Columns: CPU flags, current clocksource, available clocksources, expected RC, label
    bashunit::data_set ''                              'kvm-clock' 'kvm-clock tsc'        0 'GCP KVM with kvm-clock'
    bashunit::data_set 'constant_tsc nonstop_tsc rdtscp' 'tsc'       'kvm-clock tsc'        0 'GCP KVM with tsc'
    bashunit::data_set ''                              'acpi_pm'   'kvm-clock tsc acpi_pm' 2 'GCP KVM with wrong clocksource'
}

# @data_provider provider_gcp_kvm_clocksource
function test_gcp_kvm_clocksource() {

    #arrange
    local -r flags=$1
    TEST_CURRENT_CLOCKSOURCE=$2
    TEST_AVAILABLE_CLOCKSOURCE=$3
    local -r expected_rc=$4
    local -r label=$5
    bashunit::mock LIB_FUNC_IS_CLOUD_GOOGLE 0
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 0
    IFS=' ' read -r -a cpu_flags <<< "${flags}"

    #act
    local rc=0
    check_0300_timer_and_clocksource_intel || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function provider_nongcp_kvm_clocksource() {
    # Columns: CPU flags, current clocksource, available clocksources, expected RC, label
    bashunit::data_set ''                              'kvm-clock' 'kvm-clock tsc' 0 'non-GCP KVM with kvm-clock'
    bashunit::data_set 'constant_tsc nonstop_tsc rdtscp' 'tsc'       'kvm-clock tsc' 2 'non-GCP KVM with tsc'
}

# @data_provider provider_nongcp_kvm_clocksource
function test_nongcp_kvm_clocksource() {

    #arrange
    local -r flags=$1
    TEST_CURRENT_CLOCKSOURCE=$2
    TEST_AVAILABLE_CLOCKSOURCE=$3
    local -r expected_rc=$4
    local -r label=$5
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 0
    IFS=' ' read -r -a cpu_flags <<< "${flags}"

    #act
    local rc=0
    check_0300_timer_and_clocksource_intel || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_amazon_tsc_ok() {

    #arrange
    bashunit::mock LIB_FUNC_IS_CLOUD_AMAZON 0
    cpu_flags=('constant_tsc' 'nonstop_tsc' 'rdtscp')
    TEST_CURRENT_CLOCKSOURCE='tsc'
    TEST_AVAILABLE_CLOCKSOURCE='tsc'

    #act
    local rc=0
    check_0300_timer_and_clocksource_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'Amazon with tsc'
    assert_exit_code 0 'Expected RC=0 (ok) for Amazon with tsc' "${rc}"
}

function set_up() {

    # Reset mock variables
    cpu_flags=()
    TEST_CURRENT_CLOCKSOURCE=''
    TEST_AVAILABLE_CLOCKSOURCE=''

}
