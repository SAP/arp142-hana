# Plan: Centralized OS Validation with Environment Override

Add early validation in the main runner to prevent execution on unsupported operating systems, consolidate non-SLES/RHEL detection logic, and introduce environment variables to override detected OS/version for testing purposes.

## Steps

1. **Create new helper function `LIB_FUNC_VALIDATE_OS()` in `scripts/bin/saphana-helper-funcs`** - Centralized validation that checks if `OS_NAME` is SLES/RHEL/OL and if `OS_VERSION` meets minimum requirements (SLES ≥12.5, RHEL ≥7.9). Returns 0 if supported, 1 if outdated/EOL, 2 if completely unsupported distribution. Include logic to detect Ubuntu, Debian, CentOS, generic "Linux UNKNOWN".

2. **Add environment override mechanism in `scripts/bin/lib_linux_release`** - Before making variables readonly (lines 368-370), check for `SAPHANA_CHECK_OS_OVERRIDE` (format: `SLES:15.5` or `RHEL:9.2`). If set, parse and assign to `OS_NAME`/`OS_VERSION`. Add validation that override format is correct and log warning message about using override mode.

3. **Insert early validation in main runner `scripts/bin/saphana-check.sh`** - After library loading (around line 471), call `LIB_FUNC_VALIDATE_OS()`. On return code 2 (unsupported distro), log error with SAP Note #2235581 reference and exit with code 2. On return code 1 (outdated version), log error about EOL with SAP Note #936887 and exit with code 2. Include `--skip-os-validation` flag to bypass for backward compatibility.

4. **Refactor individual checks to remove redundant validation** - Update checks like `0000_os_support_sles.check` and `0001_os_support_rhel.check` to focus on detailed version/lifetime checks (12.5 EOL dates, etc.) rather than basic distribution detection, since main runner now handles unsupported distros. Keep `LIB_FUNC_IS_SLES/RHEL` preconditions for platform-specific checks.

5. **Create unit tests for new validation logic** - Add `scripts/tests/ValidateOS_test.sh` to test `LIB_FUNC_VALIDATE_OS()` with various inputs (Ubuntu, SLES11, RHEL6, valid SLES15.5, etc.). Add `scripts/tests/OSOverride_test.sh` to verify environment override mechanism works correctly and handles malformed input.

## Further Considerations

1. **Minimum version thresholds** - Should the early validation block SLES 12.4 and older (EOL) or only SLES 11.x and below? Option A: Block anything EOL (stricter) / Option B: Block only completely unsupported major versions (less disruptive) / Option C: Make it configurable via flag like `--min-sles-version`

2. **Override scope** - Should `SAPHANA_CHECK_OS_OVERRIDE` also fake architecture (e.g., pretend x86_64 is ppc64le)? This might help testing checksets across platforms but could cause unexpected behavior in platform-specific checks.

3. **Documentation updates** - Need to update `README.md` with new environment variable usage and `--skip-os-validation` flag, plus document the override format in docs/ folder.
