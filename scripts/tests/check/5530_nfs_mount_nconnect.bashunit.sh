#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

#mock PREREQUISITE functions
LIB_FUNC_STRINGCONTAIN() { [[ -z "${1##*"$2"*}" ]] && [[ -z "$2" || -n "$1" ]]; }

LIB_FUNC_IS_SLES() { return 0 ; }
LIB_FUNC_IS_RHEL() { return 1 ; }
LIB_FUNC_IS_CLOUD_AMAZON() { return 1 ; }

OS_VERSION='15.5'
nfs_mounts=()

grep() {
    case "$*" in
        *'/proc/mounts' )
            printf -- '%s\n' "${nfs_mounts[@]}" | command grep "$1" "$2" ;;
        *)
            command grep "$@" ;;
    esac
}

# Columns: expected RC, label, mount lines...
function provider_5530_nfs_mounts() {
    bashunit::data_set 3 'no NFS filesystem mounted' '/mnt/cpsapnfsstoracc01 cifs nofail,vers=3.0,credentials=/etc/smbcredentials/cpsapnfsstoracc01.cred,dir_mode=0777'
    bashunit::data_set 0 'correct nconnect' '0.0.0.0:/vol /hana/data nfs4 rw,noatime,vers=4.1,nconnect=4,hard,proto=tcp' '0.0.0.0:/vol /hana/data2 nfs4 rw,noatime,vers=4.1,nconnect=8,hard,proto=tcp' '0.0.0.0:/vol /hana/log nfs4 rw,noatime,vers=4.1,nconnect=2,hard,proto=tcp' '0.0.0.0:/vol /hana/shared nfs rw,noatime,vers=3,nconnect=2,hard,proto=tcp' '0.0.0.0:/vol /usr/sap nfs rw,noatime,vers=3,nconnect=2,hard,proto=tcp'
    bashunit::data_set 1 'hana log nconnect wrong' '0.0.0.0:/vol /hana/log nfs4 rw,noatime,vers=4.1,nconnect=4,hard,proto=tcp'
    bashunit::data_set 1 'hana data nconnect wrong' '0.0.0.0:/vol /hana/data nfs4 rw,noatime,vers=4.1,nconnect=2,hard,proto=tcp'
    bashunit::data_set 1 'all nconnect wrong' '0.0.0.0:/vol /hana/data nfs4 rw,noatime,vers=4.1,nconnect=4,hard,proto=tcp' '0.0.0.0:/vol /hana/log nfs rw,noatime,vers=4.1,nconnect=4,hard,proto=tcp' '0.0.0.0:/vol /hana/shared nfs rw,noatime,vers=3,nconnect=4,hard,proto=tcp'
}

# @data_provider provider_5530_nfs_mounts
function test_nfs_mounts() {
    #arrange
    local -r expected_rc=$1
    local -r label=$2
    shift 2
    nfs_mounts=("$@")

    #act
    local rc=0
    check_5530_nfs_mount_nconnect || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_nfs_nconnect_not_supported() {
    #arrange
    OS_VERSION='12.4'
    nfs_mounts=('0.0.0.0:/vol /hana/data nfs4 rw,noatime,vers=4.1,nconnect=4,hard,proto=tcp' '0.0.0.0:/vol /hana/log nfs rw,noatime,vers=4.1,hard,proto=tcp')

    #act
    local rc=0
    check_5530_nfs_mount_nconnect || rc=$?

    #assert
    assert_check_processed "${rc}" 'nconnect not supported by OS version'
    assert_exit_code 2 'Expected RC=2 for unsupported OS version' "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5530_test_loaded:-}" ]] && return 0
    _5530_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/5530_nfs_mount_nconnect.check
    source "${PROGRAM_DIR}/../../lib/check/5530_nfs_mount_nconnect.check"
}

function set_up() {
    OS_VERSION='15.5'
    nfs_mounts=()
}
