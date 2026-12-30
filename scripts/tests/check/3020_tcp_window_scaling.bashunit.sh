#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

mock_dir_3020=''

# Columns: tcp_window_scaling, tcp_rmem, tcp_wmem, rmem_max, wmem_max, expected RC, label
function provider_tcp_window_scaling() {
    bashunit::data_set 1 '4096    87380   16777216' '4096    16384   16777216' 16777216 16777216 0 'all values correct'
    bashunit::data_set 0 '4096    87380   16777216' '4096    16384   16777216' 16777216 16777216 2 'window scaling disabled'
    bashunit::data_set 1 '4096    87380   6291456'  '4096    16384   16777216' 16777216 16777216 2 'tcp_rmem max too low'
    bashunit::data_set 1 '4096    87380   16777216' '4096    16384   4194304'  16777216 16777216 2 'tcp_wmem max too low'
    bashunit::data_set 1 '4096    87380   16777216' '4096    16384   16777216' 212992   16777216 2 'core rmem_max too low'
    bashunit::data_set 1 '4096    87380   16777216' '4096    16384   16777216' 16777216 212992   2 'core wmem_max too low'
    bashunit::data_set 1 '4096    87380   33554432' '4096    16384   33554432' 33554432 33554432 0 'values higher than recommended'
}

# @data_provider provider_tcp_window_scaling
function test_tcp_window_scaling() {

    #arrange
    echo "$1" > "${mock_dir_3020}/sys/net/ipv4/tcp_window_scaling"
    echo "$2" > "${mock_dir_3020}/sys/net/ipv4/tcp_rmem"
    echo "$3" > "${mock_dir_3020}/sys/net/ipv4/tcp_wmem"
    echo "$4" > "${mock_dir_3020}/sys/net/core/rmem_max"
    echo "$5" > "${mock_dir_3020}/sys/net/core/wmem_max"
    local -r expected_rc=$6
    local -r label=$7

    #act
    local rc=0
    check_3020_tcp_window_scaling || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_3020_test_loaded:-}" ]] && return 0
    _3020_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/3020_tcp_window_scaling.check
    source "${PROGRAM_DIR}/../../lib/check/3020_tcp_window_scaling.check"
}

function set_up() {
    mock_dir_3020="${PROGRAM_DIR}/mock_proc_3020"
    mkdir -p "${mock_dir_3020}/sys/net/ipv4" "${mock_dir_3020}/sys/net/core"
    export path_to_tcp_window_scaling="${mock_dir_3020}/sys/net/ipv4/tcp_window_scaling"
    export path_to_tcp_rmem="${mock_dir_3020}/sys/net/ipv4/tcp_rmem"
    export path_to_tcp_wmem="${mock_dir_3020}/sys/net/ipv4/tcp_wmem"
    export path_to_rmem_max="${mock_dir_3020}/sys/net/core/rmem_max"
    export path_to_wmem_max="${mock_dir_3020}/sys/net/core/wmem_max"
}

function tear_down_after_script() {
    rm -rf "${PROGRAM_DIR}/mock_proc_3020"
}
