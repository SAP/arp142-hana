#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

_imds_disks_response=''

# Columns: expected RC, cloud-function RC, label, IMDS disk response
function provider_writeaccelerator_disks() {
    bashunit::data_set 3 1 'not Azure' ''
    bashunit::data_set 1 0 'IMDS unavailable' ''
    bashunit::data_set 3 0 'no Premium SSD v1 disks' '[{"lun":0,"caching":"None","managedDisk":{"storageAccountType":"StandardSSD_LRS","id":"..."}}]'
    bashunit::data_set 0 0 'Premium v1 Write Accelerator enabled' '[{"lun":0,"caching":"None","writeAcceleratorEnabled":true,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."},"diskSizeGB":512}]'
    bashunit::data_set 1 0 'Premium v1 Write Accelerator disabled' '[{"lun":8,"caching":"None","writeAcceleratorEnabled":false,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."},"diskSizeGB":4066}]'
    bashunit::data_set 0 0 'multiple Premium v1 disks all enabled' '[{"lun":0,"writeAcceleratorEnabled":true,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."}},{"lun":1,"writeAcceleratorEnabled":true,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."}}]'
    bashunit::data_set 0 0 'multiple Premium v1 disks one enabled' '[{"lun":0,"writeAcceleratorEnabled":true,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."}},{"lun":1,"writeAcceleratorEnabled":false,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."}}]'
    bashunit::data_set 1 0 'multiple Premium v1 disks none enabled' '[{"lun":0,"writeAcceleratorEnabled":false,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."}},{"lun":1,"writeAcceleratorEnabled":false,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."}}]'
    bashunit::data_set 0 0 'Premium v1 enabled with v2 and Ultra disks' '[{"lun":0,"writeAcceleratorEnabled":true,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."}},{"lun":4,"managedDisk":{"storageAccountType":"PremiumV2_LRS","id":"..."}},{"lun":5,"managedDisk":{"storageAccountType":"UltraSSD_LRS","id":"..."}}]'
    bashunit::data_set 1 0 'Premium v1 Write Accelerator field absent' '[{"lun":8,"caching":"None","managedDisk":{"storageAccountType":"Premium_LRS","id":"..."},"diskSizeGB":4066}]'
    bashunit::data_set 1 0 'Premium v2 and disabled Premium v1' '[{"lun":4,"name":"name4","createOption":"Attach","caching":"None","managedDisk":{"storageAccountType":"PremiumV2_LRS","id":"..."},"deleteOption":"Detach","diskSizeGB":4096,"toBeDetached":false},{"lun":8,"name":"name8","createOption":"Attach","caching":"None","writeAcceleratorEnabled":false,"managedDisk":{"storageAccountType":"Premium_LRS","id":"..."},"deleteOption":"Detach","diskSizeGB":4066,"toBeDetached":false}]'
}

# @data_provider provider_writeaccelerator_disks
function test_writeaccelerator_disks() {
    # arrange
    local -r expected_rc=$1
    local -r cloud_rc=$2
    local -r label=$3
    _imds_disks_response=$4
    bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT "${cloud_rc}"
    bashunit::mock curl 1

    # act
    local rc=0
    check_5550_io_writeaccelerator_azure || rc=$?

    # assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5550_test_loaded:-}" ]] && return 0
    _5550_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/5550_io_writeaccelerator_azure.check
    source "${PROGRAM_DIR}/../../lib/check/5550_io_writeaccelerator_azure.check"
}

function set_up() {
    _imds_disks_response=''
}
