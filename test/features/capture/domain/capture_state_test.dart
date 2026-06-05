// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

/// Describes a [CaptureState] via an exhaustive `switch` with no `default` arm.
///
/// The absence of a default clause is the proof that [CaptureState] is a sealed
/// union: if a future variant is added without updating this switch, the
/// analyzer fails it (non-exhaustive switch), which is exactly the guarantee
/// the controller and S02/S03 rely on.
String describe(CaptureState state) => switch (state) {
      CaptureIdle() => 'idle',
      CaptureCapturing(:final lens) => 'capturing:${lens.name}',
      CaptureAwaitingSecond(:final firstFrame) =>
        'awaitingSecond:${firstFrame.lens.name}',
      CaptureCaptured(:final record) => 'captured:${record.captureId}',
      CaptureMissed(:final reason) => 'missed:${reason.name}',
      CapturePersisting() => 'persisting',
      CapturePersisted(:final entry) => 'persisted:${entry.dayFolder}',
      CaptureReviewing(:final entry, :final record) =>
        'reviewing:${entry.dayFolder}:${record.captureId}',
      CaptureNeedsFolderPick(:final pendingRecord) =>
        'needsFolderPick:${pendingRecord.captureId}',
      CaptureFolderUnreachable(:final pendingRecord) =>
        'folderUnreachable:${pendingRecord.captureId}',
      CapturePersistFailed(:final kind, :final pendingRecord) =>
        'persistFailed:${kind.name}:${pendingRecord.captureId}',
    };

void main() {
  final capturedAt = DateTime.utc(2026, 6, 3, 8, 30);

  CaptureRecord record() => CaptureRecord(
        captureId: 'cap-1',
        startedAt: capturedAt,
        frames: [
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/back.jpg',
            capturedAt: capturedAt,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/front.jpg',
            capturedAt: capturedAt.add(const Duration(seconds: 1)),
          ),
        ],
      );

  group('CaptureState (sealed freezed union)', () {
    test('idle constructs and is a CaptureIdle', () {
      const state = CaptureState.idle();
      expect(state, isA<CaptureIdle>());
    });

    test('capturing constructs and exposes its lens', () {
      const state = CaptureState.capturing(CameraLens.back);
      expect(state, isA<CaptureCapturing>());
      expect((state as CaptureCapturing).lens, CameraLens.back);
    });

    test('captured constructs and exposes its record', () {
      final state = CaptureState.captured(record());
      expect(state, isA<CaptureCaptured>());
      expect((state as CaptureCaptured).record.captureId, 'cap-1');
    });

    test('missed constructs and exposes its reason', () {
      const state = CaptureState.missed(MissedReason.permissionDenied);
      expect(state, isA<CaptureMissed>());
      expect((state as CaptureMissed).reason, MissedReason.permissionDenied);
    });
  });

  group('CaptureState equality (per-variant)', () {
    test('structurally-equal variants are equal', () {
      expect(const CaptureState.idle(), const CaptureState.idle());
      expect(
        const CaptureState.capturing(CameraLens.back),
        const CaptureState.capturing(CameraLens.back),
      );
      expect(CaptureState.captured(record()), CaptureState.captured(record()));
      expect(
        const CaptureState.missed(MissedReason.permissionDenied),
        const CaptureState.missed(MissedReason.permissionDenied),
      );
    });

    test('capturing(back) != capturing(front)', () {
      expect(
        const CaptureState.capturing(CameraLens.back),
        isNot(const CaptureState.capturing(CameraLens.front)),
      );
    });

    test('missed(permissionDenied) != missed(permissionPermanentlyDenied)', () {
      expect(
        const CaptureState.missed(MissedReason.permissionDenied),
        isNot(
          const CaptureState.missed(
            MissedReason.permissionPermanentlyDenied,
          ),
        ),
      );
    });

    test('distinct variants are not equal', () {
      expect(const CaptureState.idle(), isNot(isA<CaptureCapturing>()));
      expect(
        const CaptureState.idle(),
        isNot(const CaptureState.missed(MissedReason.permissionDenied)),
      );
    });
  });

  group('exhaustive switch (no default arm) returns the expected branch', () {
    test('idle -> idle', () {
      expect(describe(const CaptureState.idle()), 'idle');
    });

    test('capturing(back) -> capturing:back', () {
      expect(
        describe(const CaptureState.capturing(CameraLens.back)),
        'capturing:back',
      );
    });

    test('capturing(front) -> capturing:front', () {
      expect(
        describe(const CaptureState.capturing(CameraLens.front)),
        'capturing:front',
      );
    });

    test('captured -> captured:<captureId>', () {
      expect(describe(CaptureState.captured(record())), 'captured:cap-1');
    });

    test('awaitingSecond -> awaitingSecond:<lens> (M005 UAT round 3)', () {
      final back = CapturedFrame(
        lens: CameraLens.back,
        filePath: '/tmp/back.jpg',
        capturedAt: capturedAt,
      );
      expect(
        describe(CaptureState.awaitingSecond(back)),
        'awaitingSecond:back',
      );
      expect(
        CaptureState.awaitingSecond(back),
        isA<CaptureAwaitingSecond>(),
      );
    });

    test('reviewing -> reviewing:<dayFolder>:<captureId> (M005 UAT round 3)',
        () {
      const entry = PersistedEntry(
        dayFolder: '2026-06-03',
        backFile: '2026-06-03/back.jpg',
        frontFile: '2026-06-03/front.jpg',
        entryFile: '2026-06-03/entry.json',
      );
      final state = CaptureState.reviewing(entry, record());
      expect(describe(state), 'reviewing:2026-06-03:cap-1');
      expect(state, isA<CaptureReviewing>());
    });

    test('missed reads MissedReason out of the variant', () {
      expect(
        describe(const CaptureState.missed(MissedReason.permissionDenied)),
        'missed:permissionDenied',
      );
      expect(
        describe(
          const CaptureState.missed(
            MissedReason.permissionPermanentlyDenied,
          ),
        ),
        'missed:permissionPermanentlyDenied',
      );
    });
  });
}
