#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

hana_mountinfo=()
TEST_SYSFS_DEV_BLOCK_ROOT=''

# Columns: expected RC, cloud-function RC, label, mountinfo entries, device:min_io:opt_io fixtures
function provider_xfs_stripe_sizes() {
    bashunit::data_set 3 1 'not Azure' '' ''
    bashunit::data_set 3 0 'no HANA XFS mounts' '1 1 8:0 / / rw - ext4 /dev/sda1 rw' ''
    bashunit::data_set 3 0 'device path contains hana only' '2 1 9:0 / /backup rw - ext4 /dev/hana/data_backup rw' ''
    bashunit::data_set 3 0 'similarly named mountpoints ignored' '6 1 8:5 / /hana/database rw - xfs /dev/mapper/vg_database-lv_database rw|7 1 8:6 / /hana/logical rw - xfs /dev/mapper/vg_logical-lv_logical rw' '8:5:131072:524288|8:6:131072:524288'
    bashunit::data_set 3 0 'HANA mounts are not XFS' '2 1 8:1 / /hana/data rw - ext4 /dev/mapper/vg_hana_data-lv_hana_data rw|3 1 8:2 / /hana/log  rw - ext4 /dev/mapper/vg_hana_log-lv_hana_log rw' ''
    bashunit::data_set 0 0 'data and log stripe sizes correct' '2 1 8:1 / /hana/data     rw - xfs /dev/mapper/vg_hana_data-lv_hana_data rw|3 1 8:2 / /hana/log      rw - xfs /dev/mapper/vg_hana_log-lv_hana_log rw|4 1 8:3 / /hana/data/BTP rw - xfs /dev/mapper/vg_hana_data_btp-lv_hana_data_btp rw|5 1 8:4 / /hana/log/ASD  rw - xfs /dev/mapper/vg_hana_log_asd-lv_hana_log_asd rw' '8:1:262144:1048576|8:2:65536:262144|8:3:262144:1048576|8:4:65536:262144'
    bashunit::data_set 2 0 'data stripe size incorrect' '2 1 8:1 / /hana/data     rw - xfs /dev/mapper/vg_hana_data-lv_hana_data rw|3 1 8:2 / /hana/data/BTP rw - xfs /dev/mapper/vg_hana_data_btp-lv_hana_data_btp rw' '8:1:131072:524288|8:2:131072:524288'
    bashunit::data_set 2 0 'log stripe size incorrect' '2 1 8:1 / /hana/log     rw - xfs /dev/mapper/vg_hana_log-lv_hana_log rw|3 1 8:2 / /hana/log/ASD rw - xfs /dev/mapper/vg_hana_log_asd-lv_hana_log_asd rw' '8:1:131072:524288|8:2:131072:524288'
    bashunit::data_set 3 0 'logical volumes are not striped' '2 1 8:1 / /hana/data     rw - xfs /dev/mapper/vg_hana_data-lv_hana_data rw|3 1 8:2 / /hana/data/BTP rw - xfs /dev/mapper/vg_hana_data_btp-lv_hana_data_btp rw' '8:1:4096:0|8:2:4096:0'
    bashunit::data_set 3 0 'single stripe volume is not applicable' '2 1 8:1 / /hana/data rw - xfs /dev/mapper/vg_hana_data-lv_hana_data rw' '8:1:262144:262144'
    bashunit::data_set 0 0 'data striped and log not striped' '2 1 8:1 / /hana/data rw - xfs /dev/mapper/vg_hana_data-lv_hana_data rw|3 1 8:2 / /hana/log  rw - xfs /dev/mapper/vg_hana_log-lv_hana_log rw' '8:1:262144:1048576|8:2:4096:0'
    bashunit::data_set 2 0 'correct data and incorrect log stripe size' '2 1 8:1 / /hana/data     rw - xfs /dev/mapper/vg_hana_data-lv_hana_data rw|3 1 8:2 / /hana/log      rw - xfs /dev/mapper/vg_hana_log-lv_hana_log rw|4 1 8:3 / /hana/data/BTP rw - xfs /dev/mapper/vg_hana_data_btp-lv_hana_data_btp rw|5 1 8:4 / /hana/log/ASD  rw - xfs /dev/mapper/vg_hana_log_asd-lv_hana_log_asd rw' '8:1:262144:1048576|8:2:131072:524288|8:3:262144:1048576|8:4:131072:524288'
}

# @data_provider provider_xfs_stripe_sizes
function test_xfs_stripe_sizes() {
    # arrange
    local -r expected_rc=$1
    local -r cloud_rc=$2
    local -r label=$3
    local -r mounts=$4
    local -r io_fixtures=$5
    hana_mountinfo=()
    if [[ -n "${mounts}" ]]; then
        IFS='|' read -r -a hana_mountinfo <<< "${mounts}"
    fi
    if [[ -n "${io_fixtures}" ]]; then
        local fixture
        while IFS= read -r fixture; do
            _write_io_fixture "${fixture}"
        done < <(printf '%s\n' "${io_fixtures//|/$'\n'}")
    fi
    local matching_mounts
    matching_mounts=$(printf '%s\n' "${hana_mountinfo[@]}" | command grep -sP '(?<= )/hana/(data|log)(/[^ ]*)?(?= ).* - xfs ' || true)
    if [[ -n "${matching_mounts}" ]]; then
        bashunit::mock grep <<< "${matching_mounts}"
    else
        bashunit::mock grep 1
    fi
    bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT "${cloud_rc}"

    # act
    local rc=0
    check_5560_xfs_mount_stripe_size_azure || rc=$?

    # assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5560_test_loaded:-}" ]] && return 0
    _5560_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/5560_xfs_mount_stripe_size_azure.check
    source "${PROGRAM_DIR}/../../lib/check/5560_xfs_mount_stripe_size_azure.check"
}

function set_up() {
    hana_mountinfo=()
    TEST_SYSFS_DEV_BLOCK_ROOT="${PROGRAM_DIR}/mock_sysfs_5560"
    export TEST_SYSFS_DEV_BLOCK_ROOT
    rm -rf "${TEST_SYSFS_DEV_BLOCK_ROOT}"
    mkdir -p "${TEST_SYSFS_DEV_BLOCK_ROOT}"
}

function _write_io_fixture() {
    local -r fixture=$1
    local major minor min_io opt_io
    IFS=: read -r major minor min_io opt_io <<< "${fixture}"
    local device="${major}:${minor}"
    local queue_path="${TEST_SYSFS_DEV_BLOCK_ROOT}/${device}/queue"
    mkdir -p "${queue_path}"
    printf '%s\n' "${min_io}" > "${queue_path}/minimum_io_size"
    printf '%s\n' "${opt_io}" > "${queue_path}/optimal_io_size"
}

function tear_down() {
    if [[ -n "${TEST_SYSFS_DEV_BLOCK_ROOT:-}" && -d "${TEST_SYSFS_DEV_BLOCK_ROOT}" ]]; then
        rm -rf "${TEST_SYSFS_DEV_BLOCK_ROOT}"
    fi
}
