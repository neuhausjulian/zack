# Copyright 2026 The Zack Authors.
# SPDX-License-Identifier: Apache-2.0
#
# ARB key-set parity gate (M006/S05, R004/R014): proves the DE and EN ARB
# files carry the exact same set of message keys, so every user-facing string
# is translated in both locales.
#
# R004 (no hardcoded strings, milestone-wide DE/EN coverage) and R014 (date/
# time + language override) need a COMMITTED, re-runnable parity proof, not a
# one-shot manual JSON check (MEM019: a gate's correctness is proven by a
# committed re-runnable script, mirroring verify_drift_gate.sh's discipline).
# This script parses app_en.arb and app_de.arb, computes each file's MESSAGE-key
# set (keys NOT starting with '@', excluding the @@locale directive), and
# asserts the two sets are EQUAL.
#
# It is a key-SET parity check (MEM017), NOT a value-divergence check: appTitle
# is intentionally identical EN==DE ('Zack', a proper noun), so comparing values
# would false-positive. Only the presence of keys is compared, never values.
#
# It owns its own pipeline internally (python3 heredoc) so no caller needs to
# add a pipe. python3 is the repo's available runtime for JSON parsing.
#
# Done-when: exits 0 on equal key sets and prints the shared key count; exits
# non-zero NAMING the symmetric-difference keys on mismatch.

set -euo pipefail

# Resolve the ARB directory relative to this script so the gate runs from any
# working directory (mirrors verify_fdroid_clean.sh's SCRIPT_DIR pattern).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly ARB_DIR="${SCRIPT_DIR}/../lib/l10n/arb"
readonly EN_ARB="${ARB_DIR}/app_en.arb"
readonly DE_ARB="${ARB_DIR}/app_de.arb"

# 1. Guard: both ARB files must exist. A missing ARB is a real structural
#    problem, not an environment gap -- fail loudly.
for arb in "$EN_ARB" "$DE_ARB"; do
  if [ ! -f "$arb" ]; then
    echo "::error title=ARB parity gate::ARB file '$arb' not found." >&2
    exit 1
  fi
done

# 2. Parse both files and compare their message-key sets. python3 owns the whole
#    comparison: it loads each JSON object, keeps only message keys (drop the
#    '@'-prefixed metadata entries and the '@@locale' directive), and diffs the
#    two sets. On mismatch it names the symmetric difference and exits non-zero;
#    on success it prints the shared key count. set -e propagates that exit.
python3 - "$EN_ARB" "$DE_ARB" <<'PY'
import json
import sys

en_path, de_path = sys.argv[1], sys.argv[2]


def message_keys(path):
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    # Message keys are the real strings: drop @@locale and every @-prefixed
    # metadata key (the @key descriptions). What remains is the translatable set.
    return {k for k in data if not k.startswith("@")}


en_keys = message_keys(en_path)
de_keys = message_keys(de_path)

only_en = sorted(en_keys - de_keys)
only_de = sorted(de_keys - en_keys)

if only_en or only_de:
    print(
        "::error title=ARB parity gate::DE/EN ARB message-key sets diverge "
        "(R004/R014 violation):",
        file=sys.stderr,
    )
    if only_en:
        print(f"  in EN but missing from DE: {', '.join(only_en)}", file=sys.stderr)
    if only_de:
        print(f"  in DE but missing from EN: {', '.join(only_de)}", file=sys.stderr)
    sys.exit(1)

print(
    f"PASS: DE/EN ARB message-key sets are equal -- {len(en_keys)} keys in both "
    "locales."
)
PY
