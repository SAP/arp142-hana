#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u  # treat unset variables as an error

if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# Mock variables
LIB_PLATF_POWER_POWERMODE=''
LIB_PLATF_POWER_PLATFORM_BASE=''
RETURN_POWER_POWERMODE=''
path_to_value_desc='/nonexistent/saphana-check/value_desc'

# Trim helper used by the check (mock to avoid sourcing helper-funcs)
LIB_FUNC_TRIM() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "${s}"
}

# Mock the transform function
LIB_FUNC_TRANSFORM_POWER_POWERMODE() {
    local powermode="$1"

    if [[ "${LIB_PLATF_POWER_PLATFORM_BASE:-}" =~ POWER(11|10|9) ]]; then
        case "${powermode}" in
            '0001')  powermode='Maximum Performance' ;;
            '0002')  powermode='None' ;;
            '0003')  powermode='Static' ;;
            '0004')  powermode='Dynamic Performance' ;;
            *)       powermode='Unknown';;
        esac
    else
        powermode='Unknown'
    fi

    printf -v RETURN_POWER_POWERMODE '%s' "${powermode}"
}

function test_precondition_not_ibmpower_skipped() {
    #arrange
    bashunit::mock LIB_FUNC_IS_IBMPOWER 1
    LIB_PLATF_POWER_PLATFORM_BASE='POWER10'
    LIB_PLATF_POWER_POWERMODE='0002000200020002'

    #act
    local rc=0
    check_1310_cpu_powersavings_ibmpower || rc=$?

    #assert
    assert_check_processed "${rc}" 'non-IBM Power'
    assert_exit_code 3 'Expected RC=3 (skipped) for non-IBM Power' "${rc}"
}

# Columns: power platform base, power mode, expected RC, label
function provider_lparcfg_power_modes() {
    bashunit::data_set 'POWER10' ''                 2 'unknown power mode'
    bashunit::data_set 'POWER11' '0001000100010001' 1 'POWER11 ambiguous mode 0001'
    bashunit::data_set 'POWER11' '0001000100010002' 1 'POWER11 ambiguous system mode 0001 with different partition mode'
    bashunit::data_set 'POWER11' '0002000200020002' 2 'POWER11 None mode'
    bashunit::data_set 'POWER11' '0003000300030003' 2 'POWER11 Static mode'
    bashunit::data_set 'POWER11' '0004000400040004' 2 'POWER11 Dynamic Performance'
    bashunit::data_set 'POWER11' '00ff00ff00ff00ff' 2 'POWER11 unknown mode'
    bashunit::data_set 'POWER10' '0001000100010001' 1 'POWER10 ambiguous mode 0001'
    bashunit::data_set 'POWER10' '0002000200020002' 2 'POWER10 None mode'
    bashunit::data_set 'POWER10' '0004000400040004' 2 'POWER10 Dynamic Performance'
    bashunit::data_set 'POWER10' '0003000300030003' 2 'POWER10 Static mode'
    bashunit::data_set 'POWER10' '00ff00ff00ff00ff' 2 'POWER10 unknown mode'
    bashunit::data_set 'POWER10' '0001000100010002' 1 'POWER10 ambiguous system mode 0001 with different partition mode'
    bashunit::data_set 'POWER9'  '0001000100010001' 1 'POWER9 ambiguous mode 0001'
    bashunit::data_set 'POWER9'  '0002000200020002' 2 'POWER9 None mode'
    bashunit::data_set 'POWER9'  '0004000400040004' 2 'POWER9 Dynamic Performance'
    bashunit::data_set 'POWER9'  '0003000300030003' 2 'POWER9 Static mode'
    bashunit::data_set 'POWER9'  '00ff00ff00ff00ff' 2 'POWER9 unknown mode'
    bashunit::data_set 'POWER9'  '0001000100010004' 1 'POWER9 ambiguous system mode 0001 with different partition mode'
    bashunit::data_set 'POWER10' '0002000200020004' 2 'POWER10 mixed mode'
    bashunit::data_set 'POWER9'  '0004000400040002' 2 'POWER9 mixed mode'
    bashunit::data_set 'POWER10' '0003000300030001' 2 'POWER10 invalid system mode'
    bashunit::data_set 'POWER11' '0001000100010003' 1 'POWER11 ambiguous system mode 0001 with invalid partition mode'
    bashunit::data_set 'POWER10' '0001000100010001' 1 'ambiguous fallback when value_desc file is missing'
}

# @data_provider provider_lparcfg_power_modes
function test_lparcfg_power_mode() {
    #arrange
    LIB_PLATF_POWER_PLATFORM_BASE=$1
    LIB_PLATF_POWER_POWERMODE=$2
    local -r expected_rc=$3 label=$4

    #act
    local rc=0
    check_1310_cpu_powersavings_ibmpower || rc=$?

    #assert
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}

# value_desc interface tests retain real file fixtures.
function test_value_desc_maximum_performance_ok() {
    #arrange
    local tmpfile="${PROGRAM_DIR}/mock_value_desc_1310"
    printf 'Maximum Performance' > "${tmpfile}"
    path_to_value_desc="${tmpfile}"
    # No POWERMODE / PLATFORM_BASE needed - preferred interface wins
    LIB_PLATF_POWER_POWERMODE=
    LIB_PLATF_POWER_PLATFORM_BASE=

    #act
    local rc=0
    check_1310_cpu_powersavings_ibmpower || rc=$?

    #cleanup
    rm -f "${tmpfile}"

    #assert
    assert_check_processed "${rc}" "value_desc='Maximum Performance'"
    assert_exit_code 0 "Expected RC=0 (ok) for value_desc='Maximum Performance'" "${rc}"
}

function test_value_desc_maximum_performance_with_whitespace_ok() {
    #arrange
    local tmpfile="${PROGRAM_DIR}/mock_value_desc_1310"
    # value_desc files typically have a trailing newline; also test surrounding whitespace
    printf '  Maximum Performance  \n' > "${tmpfile}"
    path_to_value_desc="${tmpfile}"

    #act
    local rc=0
    check_1310_cpu_powersavings_ibmpower || rc=$?

    #cleanup
    rm -f "${tmpfile}"

    #assert
    assert_check_processed "${rc}" 'value_desc with trailing newline/whitespace'
    assert_exit_code 0 'Expected RC=0 (ok) for value_desc with trailing newline/whitespace' "${rc}"
}

function test_value_desc_dynamic_performance_error() {
    #arrange
    local tmpfile="${PROGRAM_DIR}/mock_value_desc_1310"
    printf 'Dynamic Performance\n' > "${tmpfile}"
    path_to_value_desc="${tmpfile}"

    #act
    local rc=0
    check_1310_cpu_powersavings_ibmpower || rc=$?

    #cleanup
    rm -f "${tmpfile}"

    #assert
    assert_check_processed "${rc}" "value_desc='Dynamic Performance'"
    assert_exit_code 2 "Expected RC=2 (error) for value_desc='Dynamic Performance'" "${rc}"
}

function test_value_desc_empty_error() {
    #arrange
    local tmpfile="${PROGRAM_DIR}/mock_value_desc_1310"
    : > "${tmpfile}"
    path_to_value_desc="${tmpfile}"

    #act
    local rc=0
    check_1310_cpu_powersavings_ibmpower || rc=$?

    #cleanup
    rm -f "${tmpfile}"

    #assert
    assert_check_processed "${rc}" 'empty value_desc file'
    assert_exit_code 2 'Expected RC=2 (error) for empty value_desc file' "${rc}"
}

function test_value_desc_takes_precedence_over_lparcfg() {
    #arrange - lparcfg says Maximum Performance, but value_desc says otherwise
    local tmpfile="${PROGRAM_DIR}/mock_value_desc_1310"
    printf 'Static\n' > "${tmpfile}"
    path_to_value_desc="${tmpfile}"
    LIB_PLATF_POWER_PLATFORM_BASE='POWER11'
    LIB_PLATF_POWER_POWERMODE='0001000100010001'   # would be ambiguous via fallback

    #act
    local rc=0
    check_1310_cpu_powersavings_ibmpower || rc=$?

    #cleanup
    rm -f "${tmpfile}"

    #assert - value_desc must win, so RC=2
    assert_check_processed "${rc}" 'value_desc precedence over lparcfg'
    assert_exit_code 2 'Expected RC=2 - value_desc must take precedence over lparcfg fallback' "${rc}"
}

function set_up_before_script() {
    # Disable errexit - bashunit enables it but sourced files may return non-zero
    set +eE

    # Skip if already loaded (bashunit runs all tests in same session)
    [[ -n "${_1310_test_loaded:-}" ]] && return 0
    _1310_test_loaded=true

    #shellcheck source=../saphana-logger-stubs
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    #shellcheck source=../saphana-test-helpers
    source "${PROGRAM_DIR}/../saphana-test-helpers"

    #shellcheck source=../../lib/check/1310_cpu_powersavings_ibmpower.check
    source "${PROGRAM_DIR}/../../lib/check/1310_cpu_powersavings_ibmpower.check"
}

function set_up() {
    LIB_PLATF_POWER_POWERMODE=
    LIB_PLATF_POWER_PLATFORM_BASE=
    RETURN_POWER_POWERMODE=
    bashunit::mock LIB_FUNC_IS_IBMPOWER 0
    # Default to a non-existing path so fallback logic is exercised
    path_to_value_desc='/nonexistent/saphana-check/value_desc'
}
