#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

[[ -n "${_0090_os_kernel_tainted_test_loaded:-}" ]] && return 0
_0090_os_kernel_tainted_test_loaded=true

# Mock path for kernel tainted
path_to_kernel_tainted=''
path_to_module_taint=''
mock_module_taint_dir=''

function test_kernel_tainted_set0_untainted_ok() {

    #arrange
    echo 0 > "${path_to_kernel_tainted}"

    #act
    check_0090_os_kernel_tainted
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 0 '' "${rc}"
}

function test_kernel_tainted_set1_tainted_error() {

    #arrange
    echo 1 > "${path_to_kernel_tainted}"

    #act
    check_0090_os_kernel_tainted
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_kernel_tainted_set8_tainted_warning() {

    #arrange
    echo 8 > "${path_to_kernel_tainted}"

    #act
    check_0090_os_kernel_tainted
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 1 '' "${rc}"
}

function test_kernel_tainted_set_non_listed_tainted_warning() {

    #arrange
    echo 1048576 > "${path_to_kernel_tainted}"

    #act
    check_0090_os_kernel_tainted
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 1 '' "${rc}"
}

function test_kernel_tainted_set15_tainted_error() {

    #arrange
    echo 15 > "${path_to_kernel_tainted}"

    #act
    check_0090_os_kernel_tainted
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
}

function test_kernel_tainted_set1_lists_tainting_modules() {

    #arrange
    echo 1 > "${path_to_kernel_tainted}"

    mkdir -p "${mock_module_taint_dir}/hv_netvsc" "${mock_module_taint_dir}/hv_storvsc" "${mock_module_taint_dir}/livepatch_1"
    echo X > "${mock_module_taint_dir}/hv_netvsc/taint"
    echo X > "${mock_module_taint_dir}/hv_storvsc/taint"
    echo OK > "${mock_module_taint_dir}/livepatch_1/taint"

    bashunit::spy logCheckError

    #act
    check_0090_os_kernel_tainted
    local rc=$?

    #assert
    assert_check_processed "${rc}"
    assert_exit_code 2 '' "${rc}"
    assert_have_been_called_with_any logCheckError 'Kernel tainting module with severe flags (is: hv_netvsc:X)'
    assert_have_been_called_with_any logCheckError 'Kernel tainting module with severe flags (is: hv_storvsc:X)'
    assert_have_been_called_with_any logCheckError 'Kernel tainting module with severe flags (is: livepatch_1:OK)'
    assert_have_been_called_times 4 logCheckError
}


function set_up_before_script() {

    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"

    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/0090_os_kernel_tainted.check
    source "${PROGRAM_DIR}/../../lib/check/0090_os_kernel_tainted.check"

}

function set_up() {

    # Create temp file for mock kernel tainted path
    path_to_kernel_tainted="${PROGRAM_DIR}/mock_kernel_tainted"
    echo 0 > "${path_to_kernel_tainted}"

    mock_module_taint_dir="${PROGRAM_DIR}/mock_sys_module"
    path_to_module_taint="${mock_module_taint_dir}/*/taint"

}

function tear_down() {

    # Clean up mock file
    if [[ -f "${path_to_kernel_tainted}" ]]; then
        rm -f "${path_to_kernel_tainted}"
    fi

    if [[ -d "${mock_module_taint_dir}" ]]; then
        rm -rf "${mock_module_taint_dir}"
    fi

}
