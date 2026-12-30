#!/usr/bin/env bash
# bashunit: no-parallel-tests
# shellcheck disable=SC2329
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

#mock PREREQUISITE functions
LIB_FUNC_IS_CLOUD_GOOGLE() { return 0; }
LIB_FUNC_STRINGCONTAIN() { [[ -z "${1##*"$2"*}" ]] && [[ -z "$2" || -n "$1" ]]; }

nfs_mounts=()

grep() {
    case "$*" in
        *'/proc/mounts')
            printf -- '%s\n' "${nfs_mounts[@]}" | command grep "$1" "$2" ;;
        *)
            command grep "$@" ;;
    esac
}

# Columns: expected RC, label, mount lines...
function provider_5524_nfs_mounts() {
    bashunit::data_set 3 'no NFS filesystem mounted' '//cpsapnfsstoracc01/cgadmin /mnt/cpsapnfsstoracc01 cifs nofail,vers=3.0,credentials=/etc/smbcredentials/cpsapnfsstoracc01.cred,dir_mode=0777'
    bashunit::data_set 0 'correct mount options' '0.0.0.0:/vol /SID/mnt00001 nfs4 rw,noatime,vers=4.1,rsize=262144,wsize=262144,hard,proto=tcp' '0.0.0.0:/vol /SID/mnt00001 nfs rw,noatime,vers=4.1,rsize=262144,wsize=262144,hard,proto=tcp' '0.0.0.0:/vol /SID/mnt00001 nfs rw,noatime,vers=3,rsize=262144,wsize=262144,hard,proto=tcp'
    bashunit::data_set 1 'incorrect rsize' '0.0.0.0:/vol /SID/mnt00001 nfs4 rw,noatime,vers=4.1,rsize=1048576,wsize=262144,hard,proto=tcp'
    bashunit::data_set 1 'incorrect wsize' '0.0.0.0:/vol /SID/mnt00001 nfs4 rw,noatime,vers=4.1,rsize=262144,wsize=1048576,hard,proto=tcp'
    bashunit::data_set 1 'incorrect rsize and wsize' '0.0.0.0:/vol /SID/mnt00001 nfs4 rw,noatime,vers=4.1,rsize=64000,wsize=64000,hard,proto=tcp' '0.0.0.0:/vol /SID/mnt00001 nfs rw,noatime,vers=4.1,rsize=262144,wsize=262144,hard,proto=tcp' '0.0.0.0:/vol /SID/mnt00001 nfs rw,noatime,vers=3,rsize=262144,wsize=262144,hard,proto=tcp'
}

# @data_provider provider_5524_nfs_mounts
function test_nfs_mounts() {
    #arrange
    local -r expected_rc=$1
    local -r label=$2
    shift 2
    nfs_mounts=("$@")

    #act
    local rc=0
    check_5524_nfs_mount_rwsize_gcp || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_not_on_google_cloud() {
    #arrange
    LIB_FUNC_IS_CLOUD_GOOGLE() { return 1; }

    #act
    local rc=0
    check_5524_nfs_mount_rwsize_gcp || rc=$?

    #assert
    assert_check_processed "${rc}" 'not on Google Cloud'
    assert_exit_code 3 'Expected RC=3 when not on Google Cloud' "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5524_test_loaded:-}" ]] && return 0
    _5524_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/5524_nfs_mount_rwsize_gcp.check
    source "${PROGRAM_DIR}/../../lib/check/5524_nfs_mount_rwsize_gcp.check"
}

function set_up() {
    nfs_mounts=()
    LIB_FUNC_IS_CLOUD_GOOGLE() { return 0; }
}
