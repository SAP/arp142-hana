#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

mock_dir_3021=''
OS_LEVEL=''
LIB_FUNC_NORMALIZE_KERNEL_RETURN=''

# Mock functions (do NOT source saphana-helper-funcs)
LIB_FUNC_NORMALIZE_KERNEL() { LIB_FUNC_NORMALIZE_KERNEL_RETURN="${1%%-*}"; }
LIB_FUNC_COMPARE_VERSIONS() {
    # Simplified version comparison: returns 0 if equal, 1 if first higher, 2 if second higher
    local v1="$1" v2="$2"
    if [[ "$v1" == "$v2" ]]; then return 0; fi
    local higher
    higher=$(printf '%s\n%s' "$v1" "$v2" | sort -V | tail -1)
    if [[ "$higher" == "$v1" ]]; then return 1; else return 2; fi
}

# Columns: OS_LEVEL, is IBM Power (0=yes, 1=no), tcp_rmem, tcp_wmem, expected RC, label
function provider_tcp_window_minmid() {
    bashunit::data_set '5.4.0-default'  1 '4096    131072   16777216' '4096    16384   16777216' 0 'modern kernel correct values'
    bashunit::data_set '4.12.0-default' 1 '4096    87380   16777216'  '4096    16384   16777216' 0 'older kernel correct values'
    bashunit::data_set '5.4.0-default'  1 '8192    65536   16777216'  '4096    16384   16777216' 1 'wrong rmem MIN/MID'
    bashunit::data_set '5.4.0-default'  1 '4096    131072   16777216' '8192    32768   16777216' 1 'wrong wmem MIN/MID'
    bashunit::data_set '4.4.0-default'  0 '65536    87380   16777216' '65536    16384   16777216' 0 'IBM Power old kernel 64K page size'
    bashunit::data_set '5.4.0-default'  0 '4096    131072   16777216' '4096    16384   16777216' 0 'IBM Power modern kernel'
    bashunit::data_set '5.4.0-default'  1 '8192    65536   16777216'  '8192    32768   16777216' 1 'both rmem and wmem wrong'
}

# @data_provider provider_tcp_window_minmid
function test_tcp_window_minmid() {

    #arrange
    OS_LEVEL=$1
    if [[ $2 -eq 0 ]]; then
        bashunit::mock LIB_FUNC_IS_IBMPOWER true
    else
        bashunit::mock LIB_FUNC_IS_IBMPOWER false
    fi
    echo "$3" > "${mock_dir_3021}/sys/net/ipv4/tcp_rmem"
    echo "$4" > "${mock_dir_3021}/sys/net/ipv4/tcp_wmem"
    local -r expected_rc=$5
    local -r label=$6

    #act
    local rc=0
    check_3021_tcp_window_minmid || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3021_test_loaded:-}" ]] && return 0
    _3021_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/3021_tcp_window_minmid.check
    source "${PROGRAM_DIR}/../../lib/check/3021_tcp_window_minmid.check"
}

function set_up() {
    mock_dir_3021="${PROGRAM_DIR}/mock_proc_3021"
    mkdir -p "${mock_dir_3021}/sys/net/ipv4"
    export path_to_tcp_rmem="${mock_dir_3021}/sys/net/ipv4/tcp_rmem"
    export path_to_tcp_wmem="${mock_dir_3021}/sys/net/ipv4/tcp_wmem"
    export OS_LEVEL
}

function tear_down_after_script() {
    rm -rf "${PROGRAM_DIR}/mock_proc_3021"
}
