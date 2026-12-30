#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
TEST_current_driver=''
TEST_mwait_exposed=''

function test_non_intel_skipped() {

    #arrange
    bashunit::mock LIB_FUNC_IS_INTEL 1

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-Intel systems'
    assert_exit_code 3 'Expected RC=3 (skipped) on non-Intel systems' "${rc}"
}

function test_intel_idle_default_ok() {

    #arrange
    TEST_current_driver='intel_idle'

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'default intel_idle'
    assert_exit_code 0 'Expected RC=0 (ok) for intel_idle on default platforms' "${rc}"
}

function test_acpi_idle_warning() {

    #arrange
    TEST_current_driver='acpi_idle'

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'acpi_idle'
    assert_exit_code 1 'Expected RC=1 (warning) for acpi_idle' "${rc}"
}

function test_kvm_non_cloud_haltpoll_expected_intel_idle_warns() {

    #arrange
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 0
    TEST_current_driver='intel_idle'

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'kvm non-cloud intel_idle'
    assert_exit_code 1 'Expected RC=1 (warning) when haltpoll is expected on KVM' "${rc}"
}

function test_kvm_non_cloud_haltpoll_ok() {

    #arrange
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 0
    TEST_current_driver='haltpoll'

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'kvm non-cloud haltpoll'
    assert_exit_code 0 'Expected RC=0 (ok) when haltpoll is active on KVM' "${rc}"
}

function test_kvm_amazon_keeps_intel_idle_ok() {

    #arrange
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 0
    bashunit::mock LIB_FUNC_IS_CLOUD_AMAZON 0
    TEST_current_driver='intel_idle'

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'kvm amazon intel_idle'
    assert_exit_code 0 'Expected RC=0 (ok) for amazon KVM with intel_idle' "${rc}"
}

function test_vmware_none_with_mwait_hidden_ok() {

    #arrange
    bashunit::mock LIB_FUNC_IS_VIRT_VMWARE 0
    bashunit::mock LIB_FUNC_IS_BARE_METAL 1
    TEST_current_driver='none'
    TEST_mwait_exposed='false'

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'vmware none mwait hidden'
    assert_exit_code 0 'Expected RC=0 (ok) for VMware with none driver and hidden MWAIT' "${rc}"
}

function test_vmware_none_with_mwait_exposed_warns() {

    #arrange
    bashunit::mock LIB_FUNC_IS_VIRT_VMWARE 0
    bashunit::mock LIB_FUNC_IS_BARE_METAL 1
    TEST_current_driver='none'
    TEST_mwait_exposed='true'

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'vmware none mwait exposed'
    assert_exit_code 1 'Expected RC=1 (warning) for VMware with none driver and exposed MWAIT' "${rc}"
}

function test_unknown_driver_errors() {

    #arrange
    TEST_current_driver='mystery_idle'

    #act
    local rc=0
    check_1400_cpu_idle_driver_intel || rc=$?

    #assert
    assert_check_processed "${rc}" 'unknown driver'
    assert_exit_code 2 'Expected RC=2 (error) for unknown CPUidle driver' "${rc}"
}

function set_up_before_script() {

    set +eE

    [[ -n "${_1400_test_loaded:-}" ]] && return 0
    _1400_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1400_cpu_idle_driver_intel.check
    source "${PROGRAM_DIR}/../../lib/check/1400_cpu_idle_driver_intel.check"

}

function set_up() {

    TEST_current_driver=''
    TEST_mwait_exposed=''

    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_VIRT_KVM 1
    bashunit::mock LIB_FUNC_IS_VIRT_VMWARE 1
    bashunit::mock LIB_FUNC_IS_CLOUD_AMAZON 1
    bashunit::mock LIB_FUNC_IS_CLOUD_GOOGLE 1
    bashunit::mock LIB_FUNC_IS_SLES 0
    bashunit::mock LIB_FUNC_IS_RHEL 1
    bashunit::mock LIB_FUNC_IS_BARE_METAL 0

}
