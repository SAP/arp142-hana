# Unit Tests for Check Functions

This directory contains bashunit tests for individual check functions.

## Creating a New Test File

Use the template file `_TEMPLATE.bashunit.sh.template` as a starting point:
```bash
cp _TEMPLATE.bashunit.sh.template NNNN_check_name.bashunit.sh
```

## Test Coverage Report

Run the coverage report to see which checks are missing tests:
```bash
bash ../check-coverage-report.sh              # Full report
bash ../check-coverage-report.sh --untested-only  # Only list untested checks
```

## Critical Rules

### 0. Register a Real Assertion in Every Test

bashunit 0.34.1+ flags tests as **"risky"** when no assertion is registered during a test run.
`bashunit::fail` only increments the assertion counter when it fires (i.e., on failure), so it
does not count on the happy path. Prefer a native assertion, which always registers a result.

**Return codes:** Capture the check return code and assert it directly:
```bash
function test_example() {
    check_NNNN_check_name
    local rc=$?

    assert_exit_code 0 '' "${rc}"
}
```

Use `assert_true true` only when no meaningful native assertion applies.

### 1. ALWAYS Test for RC=99 (Unprocessed Check)

**RC=99 means "check logic never reached a conclusion"** - this is a BUG!

The 2325_vm_swappiness bug was caused by check logic that silently skipped RHEL systems,
returning the default RC=99 instead of properly executing the check.

**Every test MUST verify the check was actually processed:**
```bash
# Helper from scripts/tests/saphana-test-helpers, sourced in set_up_before_script:
#   source "${PROGRAM_DIR}/../saphana-test-helpers"
# assert_check_processed <rc> [context] fails when rc is 99

# Usage in tests
function test_rhel_check_executes() {
    LIB_FUNC_IS_RHEL() { return 0; }
    check_NNNN_check_name
    local rc=$?
    
    # CRITICAL: Always check this first!
    assert_check_processed ${rc} "RHEL"
    assert_exit_code 0 '' "${rc}"
}
```

**Runtime Detection:** The main script (`saphana-check.sh`) now logs warnings when checks return RC=99
and displays an "Unproc" (unprocessed) counter in the summary.

### 2. Use a Test-Specific Guard Variable

**WRONG** - This will break other tests:
```bash
[[ -n "${HANA_HELPER_PROGVERSION:-}" ]] && return 0
```

**CORRECT** - Use a unique guard for each test file:
```bash
[[ -n "${_NNNN_check_name_test_loaded:-}" ]] && return 0
_NNNN_check_name_test_loaded=true
```

The `HANA_HELPER_PROGVERSION` variable is set globally by `saphana-helper-funcs`. If you use it as your guard, subsequent test files won't load their check functions because the guard will trigger an early return.

### 3. Don't Source `saphana-helper-funcs`

Most tests don't need to source `saphana-helper-funcs` because:
- The functions you need (`LIB_FUNC_IS_RHEL`, `LIB_FUNC_IS_SLES`, etc.) should be mocked anyway
- Sourcing it sets `HANA_HELPER_PROGVERSION` which affects other tests

Only source these files:
```bash
source "${PROGRAM_DIR}/../saphana-logger-stubs"
source "${PROGRAM_DIR}/../../lib/check/NNNN_check_name.check"
```

### 4. Define Mock Functions at Script Level

Define your mock functions at the top of the file, outside any function:
```bash
# Mock functions
LIB_FUNC_IS_RHEL() { return 1; }
LIB_FUNC_IS_SLES() { return 0; }
```

Then reset them in `set_up()` if individual tests need different behavior.

### 5. Use TEST_ Variables for Mocking File Reads

If your check reads from `/proc` or other system files, add a `TEST_` variable pattern in the check itself:
```bash
# In the check file
if [[ -z ${TEST_MY_VALUE:-} ]]; then
    _value=$(</proc/sys/some/file)
else
    _value="${TEST_MY_VALUE}"
fi
```

### 6. Use `bashunit::mock` / `bashunit::spy` for Per-Test Doubles
Functions that only need a fixed return value for the whole file can stay script-level stubs. For values that differ per test, create the double **inside the test** (or in `set_up`); it is removed automatically after the test, so no manual reset is needed:
```bash
bashunit::mock LIB_FUNC_IS_CLOUD_IBM 0                  # exit code only
bashunit::mock GET_HANA_ARRAY_KV <<< '2.00.079.11'      # stdout (use <<<, NOT "mock fn echo text": that appends the call arguments)
bashunit::spy LIB_FUNC_COMPARE_VERSIONS                 # record calls (returns 0 unless a sequence is declared)
bashunit::mock_sequence LIB_FUNC_COMPARE_VERSIONS 1 2   # successive exit codes, last one repeats
assert_have_been_called_with LIB_FUNC_COMPARE_VERSIONS '5.14.0-687 5.14.0-687'
assert_have_been_called_with_any logCheckError 'Kernel tainting module (is: hv_netvsc:X)'
assert_have_been_called_times 4 logCheckError
```
Use a spy on `logCheckError`/`logCheckWarning`/`logCheckOk` to assert the logged message, not only the RC. Keep file based fixtures (e.g. 0090) as real files.

### 7. Use Data Providers for Table-Like Tests
When tests differ only by input and expected RC, use one test plus a provider (see `0004_os_hana_support_sles_ibmpower.bashunit.sh`):
```bash
# Columns: architecture, power base, SLES version, expected RC, label
function provider_ibmpower_sles() {
    bashunit::data_set 'ppc64le' 'POWER9' '15.6' 0 'POWER9 supported SLES'
    bashunit::data_set 'ppc64le' 'POWER9' '12.2' 2 'POWER9 unsupported SLES'
}

# @data_provider provider_ibmpower_sles
function test_ibmpower_sles_support() {
    LIB_PLATF_ARCHITECTURE=$1
    ...
    local -r expected_rc=$4 label=$5

    local rc=0
    check_0004_os_hana_support_sles_ibmpower || rc=$?
    assert_check_processed "${rc}" "${label}"
    assert_exit_code "${expected_rc}" "Expected RC=${expected_rc} for ${label}" "${rc}"
}
```
- The provider belongs to the test file that uses it; the `@data_provider` line must be within two lines of the function.
- Tests that need different mocks (e.g. IBM Cloud) get their own provider and test.
- A misspelled provider name makes the test run **zero** times and stays green: compare the `Tests:` count before and after converting.
- Keep `# bashunit: no-parallel-tests`: all rows share the file's globals.

## Running Tests

```bash
# Run all check tests
bash ./bashunit ./check/*.bashunit.sh

# Run a specific test
bash ./bashunit ./check/NNNN_check_name.bashunit.sh

# Run multiple specific tests (to verify no cross-test interference)
bash ./bashunit ./check/your_test.bashunit.sh ./check/another_test.bashunit.sh
```

## Parallel Execution

CI runs bashunit with `--parallel`. In parallel mode bashunit runs test **files** *and* the
individual test **functions** inside a file concurrently. Tests that share mock files, directories
or global mock variables (all tests using `${PROGRAM_DIR}/mock_*`) would delete or overwrite each
other's fixtures and fail randomly.

Therefore every test file with shared fixtures must have this directive as the **second line**
(directly after the shebang):

```bash
#!/usr/bin/env bash
# bashunit: no-parallel-tests
```

The file still runs in parallel with other files, only its own tests run one after another.

Rules:
- The directive is included in `_TEMPLATE.bashunit.sh.template`; remove it only if every test
  uses its own isolated fixtures (e.g. `mktemp -d`).
- Mock paths must be unique per test file (e.g. `mock_proc_3011`, not a shared `mock_proc`),
  because different files still run concurrently.

## Test Structure

```bash
#!/usr/bin/env bash
# bashunit: no-parallel-tests
set -u

# 1. PROGRAM_DIR setup
if [[ -z "${PROGRAM_DIR:-}" ]]; then
    PROGRAM_DIR="${BASH_SOURCE[0]%/*}"
    [[ "$PROGRAM_DIR" == "${BASH_SOURCE[0]}" ]] && PROGRAM_DIR="."
fi

# 2. Test-specific guard (CRITICAL!)
[[ -n "${_NNNN_test_loaded:-}" ]] && return 0
_NNNN_test_loaded=true

# 3. Mock variables
TEST_SOME_VALUE=''

# 4. Mock functions
LIB_FUNC_IS_RHEL() { return 1; }

# 5. set_up_before_script - runs once before all tests
function set_up_before_script() {
    set +eE
    source "${PROGRAM_DIR}/../saphana-logger-stubs"
    source "${PROGRAM_DIR}/../../lib/check/NNNN_check.check"
}

# 6. set_up - runs before each test
function set_up() {
    TEST_SOME_VALUE=''
    LIB_FUNC_IS_RHEL() { return 1; }
}

# 7. Test functions
function test_something() {
    # arrange
    TEST_SOME_VALUE='expected'
    
    # act
    check_NNNN_check
    local rc=$?
    
    # assert - ALWAYS check RC != 99 first!
    assert_check_processed ${rc}
    assert_exit_code 0 '' "${rc}"
}
```

## Mandatory Tests for Dual-Platform Checks

If your check supports both SLES and RHEL, you MUST include tests for both platforms:

```bash
function test_sles_check_executes() {
    LIB_FUNC_IS_RHEL() { return 1; }
    LIB_FUNC_IS_SLES() { return 0; }
    TEST_VALUE='sles_value'
    
    check_NNNN_check
    local rc=$?
    
    assert_check_processed ${rc} "SLES"
    # Additional assertions...
    assert_exit_code 0 '' "${rc}"
}

function test_rhel_check_executes() {
    LIB_FUNC_IS_RHEL() { return 0; }
    LIB_FUNC_IS_SLES() { return 1; }
    TEST_VALUE='rhel_value'
    
    check_NNNN_check
    local rc=$?
    
    assert_check_processed ${rc} "RHEL"
    # Additional assertions...
    assert_exit_code 0 '' "${rc}"
}
```

This ensures both code paths are exercised and prevents silent failures like the 2325_vm_swappiness bug.
