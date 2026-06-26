// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Static seam-discipline guard (D009/MEM023, R005/MEM006).
///
/// The milestone's central constraint is that ONLY the real storage adapters
/// import the SAF/prefs plugins; the controller, UI, and domain layers stay
/// plugin-free. That confinement is a static, VM-provable property — this test
/// is the slice's automated proof of it (the actual SAF write is device-only
/// UAT). It scans the tracked `lib/` source tree on disk and asserts which
/// files may import each plugin.
///
/// This test reads `lib/` only (tracked source); it never reads `.gsd/` or any
/// gitignored path.
void main() {
  // The three plugins under discipline, each mapped to the exact set of lib/
  // files allowed to import them. Paths are relative to the repo root and use
  // forward slashes (normalized below for the host platform).
  const allowedImporters = <String, Set<String>>{
    'package:saf_util': {
      'lib/features/storage/data/real_entry_repository.dart',
      'lib/features/storage/data/saf_folder_picker_impl.dart',
      // S02: the production read adapter. SAF document-tree listing/child
      // resolution for reads is confined here, the read-side sibling of the
      // write adapter — never leaking into the calendar/detail views.
      'lib/features/storage/data/real_entry_reader.dart',
    },
    'package:saf_stream': {
      'lib/features/storage/data/real_entry_repository.dart',
      // S02: photo/entry.json byte reads (readFileBytes) live only in the read
      // adapter, the single boundary where SAF read failures become neutral
      // DayState values.
      'lib/features/storage/data/real_entry_reader.dart',
    },
    'package:shared_preferences': {
      'lib/features/storage/data/shared_prefs_picked_tree_store.dart',
      'lib/features/storage/data/shared_prefs_geo_tag_preference_store.dart',
      // S02/M006: the production date/time format read+write adapter. The only
      // new file translating the prefs plugin into the format-choice seam.
      'lib/features/storage/data/shared_prefs_date_time_format_preference_store.dart',
      // S03/M006: the production language-override read+write adapter. The only
      // new file translating the prefs plugin into the language-override seam.
      'lib/features/storage/data/shared_prefs_language_override_store.dart',
      'lib/features/scheduling/data/shared_prefs_schedule_config_store.dart',
      'lib/features/scheduling/data/shared_prefs_schedule_state_store.dart',
      'lib/features/onboarding/data/shared_prefs_onboarding_store.dart',
    },
    // D033/MEM093: the package:image JPEG codec is confined to the three
    // data-layer byte-transform files — GPS strip (geo-off privacy guarantee),
    // thumbnail downscale, and GPS embed (geo-on path) — so the codec never
    // leaks into the read adapter, controller, or presentation layers.
    'package:image': {
      'lib/features/storage/data/geo_exif_strip.dart',
      'lib/features/storage/data/jpeg_thumbnail.dart',
      'lib/features/storage/data/geo_exif_embed.dart',
    },
    // D020/MEM023: the notification + timezone plugins are confined to the
    // single real adapter so the scheduling/notification core stays plugin-free.
    'package:flutter_local_notifications': {
      'lib/features/notifications/data/real_notification_scheduler.dart',
    },
    'package:timezone': {
      'lib/features/notifications/data/real_notification_scheduler.dart',
    },
  };

  // Layers that must stay completely plugin-free: importing any of the three
  // plugins from these subtrees is a seam violation.
  const pluginFreeSubtrees = <String>[
    'lib/features/capture/',
    // S03: the calendar/detail diary UI reads day-states only through the
    // entryReaderProvider seam, never the SAF/prefs plugins directly.
    'lib/features/diary/presentation/',
    'lib/features/storage/domain/',
    'lib/features/scheduling/domain/',
    'lib/features/notifications/domain/',
    // S04: onboarding/data legitimately holds the prefs adapter, so the
    // sanctioned importer is allow-listed above; the flow/controller (presentation)
    // and any domain logic must stay plugin-free.
    'lib/features/onboarding/presentation/',
    'lib/features/onboarding/domain/',
  ];

  /// Resolves the repo root (the dir containing `lib/` and `pubspec.yaml`).
  /// `flutter test` runs with CWD at the package root, so `lib/` is relative.
  Directory repoRoot() {
    final cwd = Directory.current;
    final lib = Directory('${cwd.path}/lib');
    expect(
      lib.existsSync(),
      isTrue,
      reason: 'expected lib/ under test CWD ${cwd.path}',
    );
    return cwd;
  }

  /// Returns the import targets (the quoted package/relative path of each
  /// `import`/`export` directive) declared in [source], ignoring directives
  /// that appear inside line or block comments.
  List<String> importTargets(String source) {
    final targets = <String>[];
    // Strip block comments first so `/* import 'package:x'; */` is ignored.
    final withoutBlockComments =
        source.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
    for (final rawLine in withoutBlockComments.split('\n')) {
      final line = rawLine.trim();
      if (line.startsWith('//')) continue;
      final match =
          RegExp(r'''^(?:import|export)\s+['"]([^'"]+)['"]''').firstMatch(line);
      if (match != null) {
        targets.add(match.group(1)!);
      }
    }
    return targets;
  }

  late Directory root;
  late List<File> dartFiles;

  setUpAll(() {
    root = repoRoot();
    final libDir = Directory('${root.path}/lib');
    dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(dartFiles, isNotEmpty, reason: 'no .dart files found under lib/');
  });

  /// Normalizes an absolute file path to a repo-root-relative, forward-slashed
  /// path for comparison against the allow-lists.
  String relPath(File f) {
    var rel = f.path.substring(root.path.length);
    rel = rel.replaceAll(r'\', '/');
    if (rel.startsWith('/')) rel = rel.substring(1);
    return rel;
  }

  for (final entry in allowedImporters.entries) {
    final plugin = entry.key;
    final allowed = entry.value;
    test('$plugin is imported only by its sanctioned adapter(s)', () {
      final importers = <String>[];
      for (final f in dartFiles) {
        final imports = importTargets(f.readAsStringSync());
        if (imports.any((i) => i == plugin || i.startsWith('$plugin/'))) {
          importers.add(relPath(f));
        }
      }
      expect(
        importers.toSet(),
        equals(allowed),
        reason: '$plugin must be confined to $allowed but was imported by '
            '$importers',
      );
    });
  }

  test('controller/UI/domain layers import no SAF/prefs plugin', () {
    final violations = <String>[];
    for (final f in dartFiles) {
      final rel = relPath(f);
      if (!pluginFreeSubtrees.any(rel.startsWith)) continue;
      final imports = importTargets(f.readAsStringSync());
      for (final plugin in allowedImporters.keys) {
        if (imports.any((i) => i == plugin || i.startsWith('$plugin/'))) {
          violations.add('$rel imports $plugin');
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'plugin-free layers must not import SAF/prefs plugins: '
          '$violations',
    );
  });
}
