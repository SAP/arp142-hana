#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
LIB_PLATF_CPU_NUMANODES=''
LIB_PLATF_CPU_SOCKETS=''
LIB_PLATF_CPU_MODELID=''
OS_VERSION=''
OS_NAME=''

function test_precondition_not_intel() {
    bashunit::mock LIB_FUNC_IS_INTEL 1

    local rc=0
    check_1210_cpu_subnuma_intel || rc=$?

    assert_check_processed "${rc}" 'non-Intel'
    assert_exit_code 3 'Expected RC=3 (skipped) for non-Intel' "${rc}"
}

function test_precondition_virtualized() {
    bashunit::mock LIB_FUNC_IS_BARE_METAL 1

    local rc=0
    check_1210_cpu_subnuma_intel || rc=$?

    assert_check_processed "${rc}" 'virtualized'
    assert_exit_code 3 'Expected RC=3 (skipped) for virtualized' "${rc}"
}

# Columns: NUMA nodes, CPU sockets, expected RC, label
function provider_unknown_topology() {
    bashunit::data_set ''  '' 1 'unknown NUMA nodes'
    bashunit::data_set '4' '' 1 'unknown CPU sockets'
}

# @data_provider provider_unknown_topology
function test_precondition_unknown_topology() {
    LIB_PLATF_CPU_NUMANODES=$1
    LIB_PLATF_CPU_SOCKETS=$2
    local -r expected_rc=$3 label=$4

    local rc=0
    check_1210_cpu_subnuma_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function test_precondition_unsupported_os() {
    bashunit::mock LIB_FUNC_IS_SLES 1
    bashunit::mock LIB_FUNC_IS_RHEL 1
    LIB_PLATF_CPU_NUMANODES=4
    LIB_PLATF_CPU_SOCKETS=4
    OS_NAME='Ubuntu'
    OS_VERSION='20.04'

    local rc=0
    check_1210_cpu_subnuma_intel || rc=$?

    assert_check_processed "${rc}" 'unsupported OS'
    assert_exit_code 2 'Expected RC=2 (error) for unsupported OS' "${rc}"
}

# Columns: NUMA nodes, CPU sockets, CPU model ID, OS version, expected RC, label
function provider_sles_subnuma() {
    bashunit::data_set 1  2 85  '15.7' 2 'NUMA disabled on SLES'
    bashunit::data_set 8  4 85  '15.4' 0 'Skylake with SNC-2 enabled'
    bashunit::data_set 4  4 85  '15.5' 0 'Skylake without SNC-2'
    bashunit::data_set 16 8 85  '15.7' 0 'Cascade Lake with SNC-2'
    bashunit::data_set 2  2 106 '15.4' 0 'Ice Lake without SNC-2'
    bashunit::data_set 4  4 79  '12.5' 0 'Broadwell with CoD disabled'
    bashunit::data_set 8  4 79  '12.4' 2 'Broadwell with CoD enabled'
    bashunit::data_set 2  2 63  '12.5' 0 'Haswell with CoD disabled'
    bashunit::data_set 4  2 63  '12.3' 2 'Haswell with CoD enabled'
    bashunit::data_set 4  4 62  '12.5' 0 'Ivy Bridge with CoD disabled'
    bashunit::data_set 8  4 62  '12.4' 2 'Ivy Bridge with CoD enabled'
    bashunit::data_set 4  4 79  '12.5' 0 'SLES 12 note assignment'
    bashunit::data_set 2  2 85  '15.4' 0 'SLES 15 note assignment'
}

# @data_provider provider_sles_subnuma
function test_sles_subnuma() {
    LIB_PLATF_CPU_NUMANODES=$1
    LIB_PLATF_CPU_SOCKETS=$2
    LIB_PLATF_CPU_MODELID=$3
    OS_VERSION=$4
    local -r expected_rc=$5 label=$6

    local rc=0
    check_1210_cpu_subnuma_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

# Columns: NUMA nodes, CPU sockets, CPU model ID, OS version, expected RC, label
function provider_rhel_subnuma() {
    bashunit::data_set 1 4 79  '8.10' 2 'NUMA disabled on RHEL'
    bashunit::data_set 4 4 79  '7.9'  0 'RHEL 7 note assignment'
    bashunit::data_set 2 2 85  '8.10' 0 'RHEL 8 note assignment'
    bashunit::data_set 8 4 106 '9.2'  0 'RHEL 9 note assignment'
}

# @data_provider provider_rhel_subnuma
function test_rhel_subnuma() {
    bashunit::mock LIB_FUNC_IS_SLES 1
    bashunit::mock LIB_FUNC_IS_RHEL 0
    LIB_PLATF_CPU_NUMANODES=$1
    LIB_PLATF_CPU_SOCKETS=$2
    LIB_PLATF_CPU_MODELID=$3
    OS_VERSION=$4
    local -r expected_rc=$5 label=$6

    local rc=0
    check_1210_cpu_subnuma_intel || rc=$?

    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_1210_test_loaded:-}" ]] && return 0
    _1210_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1210_cpu_subnuma_intel.check
    source "${PROGRAM_DIR}/../../lib/check/1210_cpu_subnuma_intel.check"
}

function set_up() {
    LIB_PLATF_CPU_NUMANODES=''
    LIB_PLATF_CPU_SOCKETS=''
    LIB_PLATF_CPU_MODELID=''
    OS_VERSION=''
    OS_NAME=''

    bashunit::mock LIB_FUNC_IS_INTEL 0
    bashunit::mock LIB_FUNC_IS_BARE_METAL 0
    bashunit::mock LIB_FUNC_IS_SLES 0
    bashunit::mock LIB_FUNC_IS_RHEL 1
}
