#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

hana_mounts=()

LIB_FUNC_STRINGCONTAIN() { [[ -z "${1##*"$2"*}" ]] && [[ -z "$2" || -n "$1" ]]; }

# Columns: expected RC, label, pipe-separated /proc/mounts entries
function provider_hana_mounts() {
    bashunit::data_set 3 'no HANA mounts' '/mnt/cpsapnfsstoracc01 cifs nofail,vers=3.0'
    bashunit::data_set 0 'all supported filesystems' 'server:/vol /hana/data xfs rw,noatime|server:/vol /hana/data gpfs rw,noatime|server:/vol /hana/data nfs rw,noatime|server:/vol /hana/data nfs4 rw,noatime|server:/vol /hana/log xfs rw,noatime|server:/vol /hana/log gpfs rw,noatime|server:/vol /hana/log nfs rw,noatime|server:/vol /hana/log nfs4 rw,noatime|0.0.0.0:/vol /hana/data/OQL xfs rw,noatime|0.0.0.0:/vol /hana/data/OQL gpfs rw,noatime|0.0.0.0:/vol /hana/data/OQL nfs rw,noatime|0.0.0.0:/vol /hana/data/OQL nfs4 rw,noatime|0.0.0.0:/vol /hana/log/OQL xfs rw,noatime|0.0.0.0:/vol /hana/log/OQL nfs rw,noatime|0.0.0.0:/vol /hana/log/OQL nfs4 rw,noatime|0.0.0.0:/vol /hana/log/OQL gpfs rw,noatime|0.0.0.0:/hana/data /hana/data nfs4 rw,relatime,vers=4.1,rsize=262144,wsize=262144|0.0.0.0:/hana/log /hana/log nfs4 rw,relatime,vers=4.1,rsize=262144,wsize=262144'
    bashunit::data_set 1 'expired certification filesystems' '0.0.0.0:/vol /hana/log ext3 rw,noatime|0.0.0.0:/vol /hana/log ocfs2 rw,noatime|0.0.0.0:/vol /hana/log mpfs rw,noatime|0.0.0.0:/vol /hana/data ext3 rw,noatime|0.0.0.0:/vol /hana/data ocfs2 rw,noatime|0.0.0.0:/vol /hana/data mpfs rw,noatime'
    bashunit::data_set 2 'unsupported filesystems' 'server:/vol /hana/data ext4 rw,noatime|server:/vol /hana/log ext4 defaults|server:/vol /hana/data btrfs rw,noatime|server:/vol /hana/log btrfs defaults'
}

# @data_provider provider_hana_mounts
function test_hana_mount_filesystems() {
    # arrange
    local -r expected_rc=$1
    local -r label=$2
    local -r mounts=$3
    if [[ -n "${mounts}" ]]; then
        IFS='|' read -r -a hana_mounts <<< "${mounts}"
    else
        hana_mounts=()
    fi
    local matched_mounts
    matched_mounts=$(printf '%s\n' "${hana_mounts[@]}" | command grep -oP '(?<= )/hana/(data|log).*' || true)
    if [[ -n "${matched_mounts}" ]]; then
        bashunit::mock grep <<< "${matched_mounts}"
    else
        bashunit::mock grep 1
    fi

    # act
    local rc=0
    check_5540_fs_hana_mount || rc=$?

    # assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5540_test_loaded:-}" ]] && return 0
    _5540_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/5540_fs_hana_mount.check
    source "${PROGRAM_DIR}/../../lib/check/5540_fs_hana_mount.check"
}

function set_up() {
    hana_mounts=()
}
