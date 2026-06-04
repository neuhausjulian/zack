# Copyright 2026 The Zack Authors.
# SPDX-License-Identifier: Apache-2.0
#
# Coverage gate over the scheduling/punctuality engine (M004/S01, D006/R005).
#
# D006/R005 deferred a coverage threshold to "when scheduling/punctuality logic
# lands in M004" — that is now. The window/picker/punctuality engine and its
# VM-fakeable store ports are the logic-heavy core the project's TDD bar exists
# for, so this gate turns a coverage regression there into a LOUD CI failure
# instead of a silent erosion.
#
# SCOPE: only the protected pure-logic sources are measured, so the gate never
# couples to incidental UI/widget coverage:
#   - lib/features/scheduling/domain/   (SchedulingWindow, pickPromptTime,
#                                         Punctuality/computePunctuality)
#   - lib/features/scheduling/data/     (ScheduleConfig/StateStore ports —
#                                         the VM-fakeable seams + value types)
#   excluding, as not-hand-written-VM-logic whose coverage is incidental:
#     - generated *.g.dart (riverpod provider codegen),
#     - shared_prefs_*.dart device-only adapters (D006/MEM006: not exercised by
#       VM unit tests; the plugin boundary is proven on-device at milestone UAT,
#       analyze-only in CI), and
#     - *_provider.dart riverpod injection seams (a single const-return line that
#       resolves the device-only adapter; the seam is overridden in every VM
#       test, so its one line is incidental like the generated provider).
#   Before M004/S03 wired the state-store provider into the controller, these
#   adapter/seam files were transitively unreferenced by any covered test and so
#   never appeared in the lcov report; wiring them in pulled their device-only
#   lines into the report, so the exclusion keeps the gate measuring the
#   hand-written VM-testable core it was built for rather than that boundary.
#
# THRESHOLD: 90% aggregate line coverage across the in-scope sources. These are
# fully unit-tested pure-Dart sources, so 90% leaves only a small margin for
# debug-only lines (e.g. a toString override) without tolerating untested logic.
# The gate sums LF (total lines) and LH (hit lines) across the scoped SF records
# and fails when hit/total < threshold, NAMING every scoped file that is itself
# below threshold so the failure points at where to add tests.
#
# CI-FRIENDLY: by default it reuses an existing coverage/lcov.info (the file the
# CI "Test (with coverage)" step already produced) so the gate does NOT re-run
# the whole suite. Pass --run-tests (or set COVERAGE_GATE_RUN_TESTS=1) to
# generate coverage first via `fvm flutter test --coverage` for a standalone
# local run.
#
# POSIX bash + awk/grep only — no extra deps. It owns its own pipeline
# internally.
#
# Done-when: exits 0 when the scoped aggregate coverage meets the threshold on
# the current green suite, and exits non-zero (naming the offending file(s)) if
# any scoped source drags the aggregate below threshold.

set -euo pipefail

# Minimum aggregate line-coverage percentage required across the scoped sources.
readonly THRESHOLD=90

# Resolve repo root relative to this script so the gate runs from any directory.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_ROOT="${SCRIPT_DIR}/.."
readonly LCOV_FILE="${REPO_ROOT}/coverage/lcov.info"

# In-scope source-path prefixes (matched against lcov SF: records). Generated
# *.g.dart files, device-only shared_prefs_*.dart adapters, and *_provider.dart
# injection seams are excluded below regardless of prefix (see SCOPE above).
readonly SCOPE_REGEX='lib/features/scheduling/(domain|data)/'

# Files excluded from the scoped measurement even when they match SCOPE_REGEX:
# generated codegen, device-only shared_preferences adapters (D006/MEM006), and
# the one-line riverpod provider seams. Matched against the lcov SF: path.
readonly EXCLUDE_REGEX='(\.g\.dart$|/shared_prefs_[^/]*\.dart$|_provider\.dart$)'

# 1. Optionally (re)generate coverage. Default path reuses the lcov.info that the
#    CI coverage step already produced, so the gate stays a cheap post-step.
run_tests=0
if [ "${COVERAGE_GATE_RUN_TESTS:-0}" = "1" ]; then
  run_tests=1
fi
for arg in "$@"; do
  case "$arg" in
    --run-tests) run_tests=1 ;;
    *)
      echo "::error title=Coverage gate::Unknown argument '$arg' (expected --run-tests or none)." >&2
      exit 1
      ;;
  esac
done

if [ "$run_tests" -eq 1 ]; then
  echo "Coverage gate: regenerating coverage via 'fvm flutter test --coverage'..."
  ( cd "$REPO_ROOT" && fvm flutter test --coverage )
fi

# 2. Guard: the lcov report must exist. A missing report on the reuse path means
#    the upstream coverage step did not run — fail loudly rather than pass empty.
if [ ! -f "$LCOV_FILE" ]; then
  echo "::error title=Coverage gate::Coverage report '$LCOV_FILE' not found. Run the CI 'Test (with coverage)' step first, or invoke this script with --run-tests to generate it." >&2
  exit 1
fi

# 3. Parse the scoped SF records, sum LF/LH, and assert the aggregate meets the
#    threshold. awk owns the whole computation (one pass, no pipe needed) and
#    emits per-file lines for any scoped source below threshold so the failure
#    branch can name them. Exit status is carried out of awk via its exit code.
awk -v scope="$SCOPE_REGEX" -v exclude="$EXCLUDE_REGEX" -v threshold="$THRESHOLD" '
  /^SF:/ { sf = substr($0, 4); inscope = (sf ~ scope && sf !~ exclude) }
  /^LF:/ && inscope { lf = substr($0, 4); total += lf; file_lf[sf] = lf }
  /^LH:/ && inscope { lh = substr($0, 4); hit += lh; file_lh[sf] = lh }
  END {
    if (total == 0) {
      printf "::error title=Coverage gate::No in-scope scheduling/punctuality sources found in the coverage report (scope: %s). The report may be stale or the sources moved.\n", scope > "/dev/stderr"
      exit 1
    }
    pct = hit * 100.0 / total
    # Always surface the per-file breakdown for transparency in CI logs.
    print "Coverage gate — scoped scheduling/punctuality sources:"
    for (f in file_lf) {
      flf = file_lf[f]; flh = file_lh[f]
      fpct = (flf > 0) ? (flh * 100.0 / flf) : 100.0
      printf "  %-62s %3d/%-3d  %5.1f%%\n", f, flh, flf, fpct
    }
    printf "Aggregate: %d/%d lines covered = %.1f%% (threshold %d%%)\n", hit, total, pct, threshold
    if (pct + 1e-9 < threshold) {
      printf "::error title=Coverage gate::Scheduling/punctuality coverage %.1f%% is below the %d%% threshold. File(s) below threshold:\n", pct, threshold > "/dev/stderr"
      for (f in file_lf) {
        flf = file_lf[f]; flh = file_lh[f]
        fpct = (flf > 0) ? (flh * 100.0 / flf) : 100.0
        if (fpct + 1e-9 < threshold) {
          printf "  %s : %.1f%% (%d/%d)\n", f, fpct, flh, flf > "/dev/stderr"
        }
      }
      exit 1
    }
    print "PASS: scheduling/punctuality coverage meets the threshold."
    exit 0
  }
' "$LCOV_FILE"
