// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// Whether a capture landed on-time or late relative to its scheduled prompt.
enum PunctualityStatus {
  /// Captured at or before `scheduledAt + grace`.
  onTime,

  /// Captured strictly after `scheduledAt + grace`.
  late,
}

/// The on-time / late verdict for a capture, with how late it was.
///
/// Plain immutable value type (freezed-free, mirroring the `SchedulingWindow` /
/// `EntryJsonData` style) so the punctuality core proves on the VM with no
/// codegen or plugin import. [lateBy] is the lateness measured from the
/// scheduled instant ([DateTime.difference] of capturedAt minus scheduledAt);
/// it is [Duration.zero] for an on-time capture. The grace boundary only
/// decides on-time vs late — it does not shift [lateBy].
class Punctuality {
  const Punctuality._(this.status, this.lateBy);

  /// An on-time verdict with zero lateness.
  const Punctuality.onTime() : this._(PunctualityStatus.onTime, Duration.zero);

  /// A late verdict; [lateBy] is how far past the scheduled instant the capture
  /// landed (capturedAt - scheduledAt).
  const Punctuality.late(Duration lateBy)
      : this._(PunctualityStatus.late, lateBy);

  /// On-time or late.
  final PunctualityStatus status;

  /// Lateness from the scheduled instant; [Duration.zero] when on-time.
  final Duration lateBy;

  /// Serializes to the reserved entry.json `punctuality` shape:
  /// `{'status': 'onTime'|'late', 'lateBy': <seconds>}`.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'status': status.name,
        'lateBy': lateBy.inSeconds,
      };

  /// Parses a serialized punctuality map.
  ///
  /// Throws [FormatException] on an unknown status string so corruption is
  /// visible (mirroring entry_json's `_lensFromName`).
  static Punctuality fromJson(Map<String, dynamic> json) {
    final status = json['status'] as String;
    final lateBy = Duration(seconds: json['lateBy'] as int);
    switch (status) {
      case 'onTime':
        return const Punctuality.onTime();
      case 'late':
        return Punctuality.late(lateBy);
      default:
        throw FormatException('Unknown punctuality status: $status');
    }
  }
}

/// Computes punctuality for a capture against its scheduled prompt instant.
///
/// Both instants are normalized to UTC before comparison (matching entry_json's
/// UTC normalization) so the verdict is timezone-stable. The boundary is
/// inclusive: a capture at exactly `scheduledAt + grace` is on-time; strictly
/// later is late. [grace] defaults to 5 minutes.
///
/// `lateBy` is measured from the scheduled instant itself
/// (`capturedAt - scheduledAt`), not from the grace boundary, so the recorded
/// lateness reflects the true gap from when the prompt was due.
Punctuality computePunctuality(
  DateTime scheduledAt,
  DateTime capturedAt, {
  Duration grace = const Duration(minutes: 5),
}) {
  final scheduledUtc = scheduledAt.toUtc();
  final capturedUtc = capturedAt.toUtc();
  final deadline = scheduledUtc.add(grace);
  if (!capturedUtc.isAfter(deadline)) {
    return const Punctuality.onTime();
  }
  return Punctuality.late(capturedUtc.difference(scheduledUtc));
}
