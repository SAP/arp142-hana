#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

#mock PREREQUISITE functions
LIB_FUNC_IS_CLOUD_MICROSOFT() { return 1 ; }
LIB_FUNC_IS_CLOUD_AMAZON() { return 1 ; }
LIB_FUNC_IS_CLOUD_GOOGLE() { return 1 ; }
LIB_FUNC_IS_VIRT_VMWARE() { return 1 ; }
LIB_FUNC_IS_VIRT_KVM() { return 1 ; }
LIB_FUNC_IS_VIRT_XEN() { return 1 ; }
LIB_FUNC_IS_SLES() { return 0 ; }
LIB_FUNC_IS_RHEL() { return 1 ; }

LIB_FUNC_STRINGCONTAIN() { [[ -z "${1##*"$2"*}" ]] && [[ -z "$2" || -n "$1" ]]; }

# Mock variables
io_scheduler=()

grep() {
    case "$*" in
        *'scheduler' )  printf "%s\n" "${io_scheduler[@]}" ;;
        *)              command grep "$@" ;;
    esac
}

# Columns: expected RC, space separated schedulers (one per block device), label
function provider_io_scheduler() {
    bashunit::data_set 0 '[noop]' '1 scheduler ok'
    bashunit::data_set 1 '[cfq]' '1 scheduler wrong'
    bashunit::data_set 0 '[noop] [deadline]' '2 schedulers both ok'
    bashunit::data_set 1 '[cfq] [anticipatory]' '2 schedulers both wrong'
    bashunit::data_set 1 '[cfq] [mq-deadline]' '2 schedulers 1 wrong'
    bashunit::data_set 0 '[noop] [none] [deadline] [mq-deadline]' '4 schedulers all ok'
    bashunit::data_set 1 '[cfq] [none] [deadline] [mq-deadline]' '4 schedulers 1 wrong'
}

# @data_provider provider_io_scheduler
function test_io_scheduler_blockdevices() {
    #arrange
    local -r expected_rc=$1
    local -r label=$3
    read -r -a io_scheduler <<< "$2"

    #act
    local rc=0
    check_5010_io_scheduler_blockdevices || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5010_test_loaded:-}" ]] && return 0
    _5010_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/5010_io_scheduler_blockdevices.check
    source "${PROGRAM_DIR}/../../lib/check/5010_io_scheduler_blockdevices.check"
}

function set_up() {
    io_scheduler=()
}
