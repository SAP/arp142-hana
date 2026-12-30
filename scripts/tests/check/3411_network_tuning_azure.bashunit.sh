#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

function set_up_before_script() {

    set +eE

    [[ -n "${_3411_test_loaded:-}" ]] && return 0
    _3411_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/3411_network_tuning_azure.check
    source "${PROGRAM_DIR}/../../lib/check/3411_network_tuning_azure.check"
}

function set_up() {
    bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT 0

    path_to_tcp_congestion_control="${PROGRAM_DIR}/mock_3411_tcp_congestion_control"
    path_to_default_qdisc="${PROGRAM_DIR}/mock_3411_default_qdisc"
    path_to_tcp_frto="${PROGRAM_DIR}/mock_3411_tcp_frto"
    path_to_netdev_budget="${PROGRAM_DIR}/mock_3411_netdev_budget"

    echo -n "bbr" > "${path_to_tcp_congestion_control}"
    echo -n "fq" > "${path_to_default_qdisc}"
    echo -n "0" > "${path_to_tcp_frto}"
    echo -n "1000" > "${path_to_netdev_budget}"
}

function tear_down() {
    rm -f "${PROGRAM_DIR}/mock_3411_tcp_congestion_control" \
          "${PROGRAM_DIR}/mock_3411_default_qdisc" \
          "${PROGRAM_DIR}/mock_3411_tcp_frto" \
          "${PROGRAM_DIR}/mock_3411_netdev_budget"
}

function test_all_ok() {

    #act
    local rc=0
    check_3411_network_tuning_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'all tuning values recommended'
    assert_exit_code 0 'Expected all Azure tuning values to pass' "${rc}"
}

# Columns: parameter, incorrect value, label
function provider_wrong_network_tuning() {
    bashunit::data_set 'tcp_congestion_control' 'cubic' 'wrong congestion control'
    bashunit::data_set 'default_qdisc' 'pfifo_fast' 'wrong qdisc'
    bashunit::data_set 'tcp_frto' '2' 'wrong tcp_frto'
    bashunit::data_set 'netdev_budget' '300' 'wrong netdev budget'
}

# @data_provider provider_wrong_network_tuning
function test_wrong_network_tuning_warning() {

    #arrange
    case "$1" in
        tcp_congestion_control) echo -n "$2" > "${path_to_tcp_congestion_control}" ;;
        default_qdisc) echo -n "$2" > "${path_to_default_qdisc}" ;;
        tcp_frto) echo -n "$2" > "${path_to_tcp_frto}" ;;
        netdev_budget) echo -n "$2" > "${path_to_netdev_budget}" ;;
    esac

    #act
    local rc=0
    check_3411_network_tuning_azure || rc=$?

    #assert
    assert_check_processed "${rc}" "$3"
    assert_exit_code 1 "Expected warning for $3" "${rc}"
}

function test_netdev_budget_higher_ok() {

    #arrange
    echo -n "2000" > "${path_to_netdev_budget}"

    #act
    local rc=0
    check_3411_network_tuning_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'higher netdev budget'
    assert_exit_code 0 'Expected higher netdev budget to pass' "${rc}"
}

function test_not_azure_skip() {

    #arrange
    bashunit::mock LIB_FUNC_IS_CLOUD_MICROSOFT 1

    #act
    local rc=0
    check_3411_network_tuning_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'not Azure'
    assert_exit_code 3 'Expected check to skip outside Azure' "${rc}"
}

function test_all_wrong_warning() {

    #arrange
    echo -n "cubic" > "${path_to_tcp_congestion_control}"
    echo -n "pfifo_fast" > "${path_to_default_qdisc}"
    echo -n "2" > "${path_to_tcp_frto}"
    echo -n "300" > "${path_to_netdev_budget}"

    #act
    local rc=0
    check_3411_network_tuning_azure || rc=$?

    #assert
    assert_check_processed "${rc}" 'all tuning values wrong'
    assert_exit_code 1 'Expected warning when all Azure tuning values are wrong' "${rc}"
}
