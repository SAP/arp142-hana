#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
pmem_xfs_mounts=()

# Mock functions
LIB_FUNC_STRINGCONTAIN() { [[ -z "${1##*"$2"*}" ]] && [[ -z "$2" || -n "$1" ]]; }

grep() {

    case "$*" in
        '-qs ^/dev/pmem'*)  [[ ${#pmem_xfs_mounts[@]} -ge 1 ]] && return 0 ;;

        '-s ^/dev/pmem'*)   #fake $(grep -s '^/dev/pmem.*xfs' /proc/mounts)
                            [[ ${#pmem_xfs_mounts[@]} -ge 1 ]] || return 1
                            printf "%s\n" "${pmem_xfs_mounts[@]:-}" ;;

        *)                  command grep "$@" ;; # bashunit requires grep
    esac

}


# Columns: expected RC, label, mount lines...
function provider_pmem_xfs_mountoption() {
    bashunit::data_set 3 'pmem xfs not mounted'
    bashunit::data_set 0 'dax=always' '/dev/pmem0 /hana/pmem/XXX/pmem0 xfs rw,relatime,attr2,dax=always,inode64,noquota 0 0'
    bashunit::data_set 1 'legacy dax' '/dev/pmem0 /hana/pmem/XXX/pmem0 xfs rw,relatime,attr2,dax=always,inode64,noquota 0 0' '/dev/pmem1 /hana/pmem/XXX/pmem1 xfs rw,relatime,attr2,dax,inode64,noquota 0 0'
    bashunit::data_set 2 'no dax' '/dev/pmem3 /hana/pmem/YYY/pmem3 xfs rw,relatime,attr2,inode64,noquota 0 0'
    bashunit::data_set 2 'dax=inode' '/dev/pmem4 /hana/pmem/YYY/pmem4 xfs rw,relatime,attr2,dax=inode,inode64,noquota 0 0'
    bashunit::data_set 2 'dax=never' '/dev/pmem5 /hana/pmem/YYY/pmem5 xfs rw,relatime,attr2,dax=never,inode64,noquota 0 0'
    bashunit::data_set 2 'all wrong dax settings' '/dev/pmem3 /hana/pmem/YYY/pmem3 xfs rw,relatime,attr2,inode64,noquota 0 0' '/dev/pmem4 /hana/pmem/YYY/pmem4 xfs rw,relatime,attr2,dax=inode,inode64,noquota 0 0' '/dev/pmem5 /hana/pmem/YYY/pmem5 xfs rw,relatime,attr2,dax=never,inode64,noquota 0 0'
}

# @data_provider provider_pmem_xfs_mountoption
function test_pmem_xfs_mountoption() {

    #arrange
    local -r expected_rc=$1
    local -r label=$2
    shift 2
    pmem_xfs_mounts=("$@")

    #act
    local rc=0
    check_4150_pmem_xfs_mountoption_dax || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_4150_test_loaded:-}" ]] && return 0
    _4150_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/4150_pmem_xfs_mountoption_dax.check
    source "${PROGRAM_DIR}/../../lib/check/4150_pmem_xfs_mountoption_dax.check"

}

function set_up() {

    # Reset mock variables
    pmem_xfs_mounts=()

}
