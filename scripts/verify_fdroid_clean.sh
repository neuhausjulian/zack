# Copyright 2026 The Zack Authors.
# SPDX-License-Identifier: Apache-2.0
#
# F-Droid cleanliness gate (M003/S02, D017): proves the resolved Android
# runtime classpath carries no proprietary Google dependencies.
#
# R009/NFR-6 requires the diary stay free of com.google.android.gms,
# Play Services, and Firebase. saf_util/saf_stream were verified clean by
# reading their build.gradle.kts at the repo source, but a repo-level read is
# weaker than the resolved Gradle graph of the real integration. This script is
# the committed, re-runnable strong check: it runs the app-module dependency
# report and greps the resolved classpath for the proprietary surfaces.
#
# It owns its own pipeline internally so no caller needs to add a pipe. If the
# Android SDK / gradlew is unavailable (e.g. a CI VM or a Flutter-only dev box),
# it prints a clear SKIP and exits 0 -- the strong built-tree grep then runs on
# the UAT machine (D017 revisable clause). When the report IS producible it must
# perform the grep.
#
# Done-when: exits 0 on a clean resolved classpath (or a justified SKIP), and
# names the offending dependency line on failure.

set -euo pipefail

# Fixed proprietary-surface strings, matched case-insensitively against the
# resolved dependency report. These are the exact markers R009/NFR-6 forbids.
readonly PROPRIETARY_PATTERN='com\.google\.android\.gms|play-services|firebase'

# Resolve the android module relative to this script so the gate runs from any
# working directory.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly ANDROID_DIR="${SCRIPT_DIR}/../android"

# 1. Guard: the Android module must exist. A missing android/ dir is a real
#    structural problem, not an environment gap -- fail loudly.
if [ ! -d "$ANDROID_DIR" ]; then
  echo "::error title=F-Droid gate::Android module '$ANDROID_DIR' not found." >&2
  exit 1
fi

# 2. Guard: gradlew and an Android SDK are required to produce the report. When
#    either is missing this environment cannot resolve the classpath, so SKIP
#    (exit 0) and defer the strong grep to the UAT machine (D017). We detect the
#    SDK via the usual env vars or a local.properties sdk.dir line.
sdk_available() {
  if [ -n "${ANDROID_HOME:-}" ] || [ -n "${ANDROID_SDK_ROOT:-}" ]; then
    return 0
  fi
  if [ -f "${ANDROID_DIR}/local.properties" ] \
    && grep -q '^sdk\.dir=' "${ANDROID_DIR}/local.properties"; then
    return 0
  fi
  return 1
}

if [ ! -x "${ANDROID_DIR}/gradlew" ]; then
  echo "SKIP: ${ANDROID_DIR}/gradlew not found or not executable -- cannot" \
    "resolve the Android classpath here. The strong F-Droid grep runs on the" \
    "UAT machine (D017 revisable clause)."
  exit 0
fi

if ! sdk_available; then
  echo "SKIP: no Android SDK found (ANDROID_HOME / ANDROID_SDK_ROOT unset and" \
    "no sdk.dir in android/local.properties) -- cannot resolve the classpath" \
    "here. The strong F-Droid grep runs on the UAT machine (D017)."
  exit 0
fi

# 3. Produce the resolved dependency report. Prefer the release runtime
#    classpath (the artifact a release build actually ships); fall back to the
#    whole app-module report if that configuration name is unavailable.
report="$(mktemp)"
trap 'rm -f "$report"' EXIT

cd "$ANDROID_DIR"
if ! ./gradlew :app:dependencies --configuration releaseRuntimeClasspath \
  >"$report" 2>&1; then
  # The named configuration may not exist (plugin/AGP version differences); fall
  # back to the full app-module dependency report before giving up.
  if ! ./gradlew :app:dependencies >"$report" 2>&1; then
    echo "::error title=F-Droid gate::Failed to produce the app dependency" \
      "report. Last 20 lines:" >&2
    tail -20 "$report" >&2
    exit 1
  fi
fi

# 4. Grep the resolved report case-insensitively for the proprietary surfaces.
#    grep exits non-zero when there is no match -- that is the clean path here,
#    so guard it against set -e.
if matches="$(grep -Ein "$PROPRIETARY_PATTERN" "$report")"; then
  echo "::error title=F-Droid gate::Proprietary dependency found in the" \
    "resolved Android classpath (R009/NFR-6 violation):" >&2
  echo "$matches" >&2
  exit 1
fi

# 5. Clean: the resolved classpath named no proprietary surface.
echo "PASS: resolved Android classpath is F-Droid clean -- no gms/play-services/firebase."
exit 0
