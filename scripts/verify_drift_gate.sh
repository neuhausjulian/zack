# Copyright 2026 The Zack Authors.
# SPDX-License-Identifier: Apache-2.0
#
# Negative-proof self-test for the codegen-drift gate (M001/S04, First Proof).
#
# A green CI on a clean tree proves nothing about whether the drift gate FAILS
# on drift. This script is the committed, re-runnable negative proof: it dirties
# a tracked generated surface, runs the SAME per-surface check the CI gate uses
# (`git diff --exit-code -- 'lib/l10n/gen'`), and asserts the check fires
# (non-zero exit). It always restores the tree via a trap so the proof is
# self-cleaning, and it refuses to run against an already-dirty tree to avoid a
# false signal. Pure bash + git — no Flutter/dart needed, fast in CI and local.
#
# Done-when: exits 0 on a clean tree, leaves the tree clean, and names the
# drifted surface in its failure branch.

set -euo pipefail

# Primary target: the gen-l10n surface the CI gate guards. Restoring this exact
# path (rather than the whole tree) keeps cleanup scoped to what we mutated.
readonly TARGET_FILE="lib/l10n/gen/app_localizations.dart"
readonly TARGET_SURFACE="lib/l10n/gen"

# 1. Refuse to run against an already-dirty tree: a pre-existing diff would make
#    the gate "fire" for reasons unrelated to our injected drift (false signal).
if ! git diff --exit-code >/dev/null 2>&1; then
  echo "::error title=Drift gate self-test::Working tree is already dirty before the test. Commit or stash changes first — running the negative proof against a dirty tree gives a false signal." >&2
  exit 1
fi

if [ ! -f "$TARGET_FILE" ]; then
  echo "::error title=Drift gate self-test::Target generated file '$TARGET_FILE' not found. The gen-l10n surface must exist for this proof to be meaningful." >&2
  exit 1
fi

# 7. Always restore the mutated file, even on failure, via an EXIT trap. Scoped
#    to the single surface we touched so we never clobber unrelated changes.
restore() {
  git checkout -- "$TARGET_FILE" 2>/dev/null || true
}
trap restore EXIT

# 4. Dirty the tracked generated file with a single benign comment line.
echo "// drift-gate-selftest" >>"$TARGET_FILE"

# 5. Run the SAME per-surface check the CI gate uses, capturing its exit code
#    without letting `set -e` abort the script.
if git diff --exit-code -- "$TARGET_SURFACE" >/dev/null 2>&1; then
  # 6. Diff was clean despite our mutation — the gate FAILED to fire. Restore
  #    happens via the EXIT trap; we just name the surface and fail loudly.
  echo "::error title=Drift gate self-test::Drift gate FAILED to fire — '$TARGET_SURFACE' was modified but 'git diff --exit-code -- $TARGET_SURFACE' reported clean. The gate is not catching drift on this surface." >&2
  exit 1
fi

# Gate fired correctly (non-zero diff exit) on the named surface.
echo "Drift gate fired as expected on surface '$TARGET_SURFACE' (injected drift detected)."

# 7/8. Restore now and assert the tree is clean again. The EXIT trap is a
#      backstop; restoring here lets us verify cleanliness before exit 0.
restore
trap - EXIT

if ! git diff --exit-code >/dev/null 2>&1; then
  echo "::error title=Drift gate self-test::Failed to restore the working tree after the test — '$TARGET_SURFACE' is still dirty. Inspect 'git status' and restore manually." >&2
  exit 1
fi

# 9. Success: the gate fired on drift AND the tree was restored clean.
echo "PASS: drift gate correctly fires on '$TARGET_SURFACE' and the working tree was restored clean."
exit 0
