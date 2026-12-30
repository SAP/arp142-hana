#!/usr/bin/env bash
# bashunit: no-parallel-tests
# shellcheck disable=SC2329
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

declare -i sles4sap_rc=1
declare LIB_PLATF_RAM_MiB_AVAILABLE=0

function test_pgc_limit_not_configurable() {
    #arrange
    path_to_pgcache_limit_mb='tmp123456$'

    #act
    local rc=0
    check_5100_pagecache_limit_sles || rc=$?

    #assert
    assert_check_processed "${rc}" 'not configurable'
    assert_exit_code 3 'Expected RC=3 for not configurable' "${rc}"
}

# Columns: SLES4SAP rc (0=yes), pagecache_limit_mb, RAM MiB, expected RC, label
function provider_pgc_limit() {
    bashunit::data_set 1 0 262144 0 'zero limit ok'
    bashunit::data_set 0 4096 262144 1 'SLES4SAP 256G limit set'
    bashunit::data_set 0 10486 524288 1 'SLES4SAP 512G limit set'
    bashunit::data_set 0 4000 262144 2 'SLES4SAP 256G limit wrong'
    bashunit::data_set 1 4096 262144 2 'SLES 256G limit set but not supported'
    bashunit::data_set 1 10486 524288 2 'SLES 512G limit set but not supported'
    bashunit::data_set 1 4000 262144 2 'SLES 256G limit wrong and not supported'
}

# @data_provider provider_pgc_limit
function test_pgc_limit() {
    #arrange
    sles4sap_rc=$1
    path_to_pgcache_limit_mb="${PROGRAM_DIR}/mock_pagecache_limit_mb_5100"
    echo "$2" > "${path_to_pgcache_limit_mb}"
    LIB_PLATF_RAM_MiB_AVAILABLE=$3
    local -r expected_rc=$4
    local -r label=$5

    #act
    local rc=0
    check_5100_pagecache_limit_sles || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

function set_up_before_script() {
    set +eE

    [[ -n "${_5100_test_loaded:-}" ]] && return 0
    _5100_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"
    #shellcheck source=../../lib/check/5100_pagecache_limit_sles.check
    source "${PROGRAM_DIR}/../../lib/check/5100_pagecache_limit_sles.check"
}

function set_up() {
    sles4sap_rc=1
    LIB_PLATF_RAM_MiB_AVAILABLE=0
    LIB_FUNC_IS_SLES() { return 0 ; }
    LIB_FUNC_IS_SLES4SAP() { return "${sles4sap_rc}" ; }
    echo 0 > "${PROGRAM_DIR}/mock_pagecache_limit_mb_5100"
}

function tear_down_after_script() {
    rm -f "${PROGRAM_DIR}/mock_pagecache_limit_mb_5100"
}
