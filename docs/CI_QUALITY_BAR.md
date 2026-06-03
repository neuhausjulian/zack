<!-- Copyright 2026 The Zack Authors. -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# M001 CI Quality Bar

The proven quality contract for the Zack app, enforced on every push and pull
request by `.github/workflows/ci.yml` on a **fresh clone** (acceptance #6/#7).
Each CI step maps 1:1 to one of the items below so a failure localizes fast.

This is the M001 contract. Coverage gating and on-device/Android builds are
deliberately deferred (see notes); they are not part of this bar.

## 1. Lint — zero warnings

- **Command:** `flutter analyze`
- **Contract:** zero warnings under [`very_good_analysis`](https://pub.dev/packages/very_good_analysis)
  (NFR-8 / TR-6), measured over **hand-written code only**.
- **Generated surfaces are analyzer-excluded** in `analysis_options.yaml`
  (`**/*.g.dart`, `**/*.freezed.dart`, `lib/l10n/gen/**`) — those are
  drift-checked (item 3), not linted. "Zero warnings" therefore means the code
  we author is clean, not that generated output happens to pass lints.

## 2. Tests — green

- **Command:** `flutter test`
- **Contract:** the full suite passes — unit + widget + the **DE+EN
  app-boot integration test** (`test/app_boot_test.dart`).
- The boot test is the integration leg: it boots the fully assembled app
  (`ProviderScope` + `ZackApp` + go_router + theme + gen-l10n) and asserts it
  pumps to the placeholder screen in **both `en` and `de`**, with the rendered
  foundation string genuinely diverging per locale. It runs on the Flutter test
  VM with the standard `flutter_test` binding (no emulator, MEM006) and is
  S04-owned — see the contract comment above `main()` in that file. It must NOT
  be migrated to `package:integration_test`, which would force an on-device
  build and drop it from `flutter test`.

## 3. Codegen-drift — fail loudly, name the surface

- **Command (per surface):** `git diff --exit-code` after re-running each
  generator on a fresh checkout.
- **Surfaces guarded:**
  - **build_runner** (freezed + riverpod_generator): `*.g.dart` / `*.freezed.dart`
  - **gen-l10n** (ARB → Dart): `lib/l10n/gen`
  - plus a repository-wide backstop catching any other generated artifact.
- **Contract:** committed generated code must match a fresh run. On mismatch the
  gate exits non-zero and **names the drifted surface** in `::error::` output so
  the fix (re-run that generator and commit) is unambiguous. This is M001's one
  actively-guarded failure mode.
- **Committed negative proof:** `scripts/verify_drift_gate.sh` is a
  re-runnable self-test that injects drift into the gen-l10n surface, asserts the
  same per-surface check **fires** (non-zero exit) and names the surface, then
  self-restores the tree. A green CI on a clean tree proves the gate runs; this
  script proves it actually *fails on drift* (it is not theater).

## 4. Coverage — reported, NOT gated

- **Command:** `flutter test --coverage`, with `coverage/lcov.info` uploaded as
  the `coverage-lcov` CI artifact.
- **Contract:** coverage is collected for **visibility only** (D006). No
  threshold gates the build in M001. The coverage gate lands in **M004**, when
  the scheduling logic that warrants it arrives.

## 5. SDK / toolchain pins

- **Flutter SDK** is pinned from `.fvmrc` — the same pin FVM uses locally — read
  by [`kuhnroyal/flutter-fvm-config-action`](https://github.com/kuhnroyal/flutter-fvm-config-action)
  and installed by [`subosito/flutter-action`](https://github.com/subosito/flutter-action)
  (MEM011). That puts the pinned `flutter`/`dart` on `PATH`, so every gated CI
  command runs the exact pinned SDK — equivalent to the local `fvm flutter …`
  invocations, without the slow uncached `fvm install` on each run.
- **Java** Temurin 17 is provisioned (AGP 9.x floor) though no Android build
  runs in M001.
- **No emulator / no Android build in M001** (D006, MEM006): analyze and tests
  run on the Flutter test VM only. On-device automation is deferred past M001.

## R009 regression guardrails (licensing / F-Droid)

- Every hand-written source carries the two-line SPDX header
  `// SPDX-License-Identifier: Apache-2.0`.
- No proprietary dependency (no FCM, no Google Play Services) is in
  `pubspec.yaml`; the app stays F-Droid-installable.
