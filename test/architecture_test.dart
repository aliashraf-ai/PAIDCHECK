/// Enforces the dependency rules in ARCHITECTURE.md. A violation fails the build.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Files (relative to `lib/`, forward slashes) that belong to the domain layer.
/// A trailing `/` means "everything under this folder".
const domainPaths = <String>[
  'core/models/',
  'core/money.dart',
  'core/names.dart',
  'core/time.dart',
  'core/rules_shape.dart',
  'matcher/',
  // Screenshot OCR: everything except the ML Kit engine and the asset loader.
  'check/image_hash.dart',
  'check/ocr_engine.dart',
  'check/receipt_extractor.dart',
  'check/receipt_rules.dart',
  'check/receipt_time.dart',
  'check/screenshot_reader.dart',
];

/// Imports a domain file may never use.
final _forbiddenInDomain = <RegExp>[
  RegExp(r'^package:flutter/'),
  RegExp(r'^package:flutter_'),
  RegExp(r'^package:drift'),
  RegExp(r'^package:sqlite'),
  RegExp(r'^package:path_provider'),
  RegExp(r'^package:http'),
  RegExp(r'^package:dio'),
  RegExp(r'^package:google_mlkit'),
  RegExp(r'^package:in_app_purchase'),
  RegExp(r'^dart:io'),
  RegExp(r'^dart:ui'),
  RegExp(r'^dart:isolate'),
];

class _Import {
  final String file;
  final String uri;
  _Import(this.file, this.uri);
}

Iterable<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));

String _rel(File f) => p.relative(f.path, from: 'lib').replaceAll('\\', '/');

List<_Import> _imports(File f) {
  final re = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);
  return re
      .allMatches(f.readAsStringSync())
      .map((m) => _Import(_rel(f), m.group(1)!))
      .toList();
}

bool _inSet(String relPath, List<String> set) => set.any(
      (s) => s.endsWith('/') ? relPath.startsWith(s) : relPath == s,
    );

/// Resolves an import to a `lib/`-relative path, or null for dart:/package: libs.
String? _resolveLocal(_Import i) {
  if (i.uri.startsWith('dart:')) return null;
  if (i.uri.startsWith('package:paidcheck/')) {
    return i.uri.substring('package:paidcheck/'.length);
  }
  if (i.uri.startsWith('package:')) return null;
  return p.normalize(p.join(p.dirname(i.file), i.uri)).replaceAll('\\', '/');
}

void main() {
  final libFiles = _dartFiles('lib').toList();

  group('domain layer is pure', () {
    final domain = libFiles.where((f) => _inSet(_rel(f), domainPaths)).toList();

    test('the domain set is not empty (guards against a typo in the path list)', () {
      expect(domain, isNotEmpty);
    });

    test('domain files import no Flutter, drift, platform or network library', () {
      final bad = <String>[];
      for (final f in domain) {
        for (final i in _imports(f)) {
          if (_forbiddenInDomain.any((r) => r.hasMatch(i.uri))) {
            bad.add('${i.file} imports ${i.uri}');
          }
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });

    test('domain files import only other domain files', () {
      final bad = <String>[];
      for (final f in domain) {
        for (final i in _imports(f)) {
          final target = _resolveLocal(i);
          if (target != null && !_inSet(target, domainPaths)) {
            bad.add('${i.file} imports ${i.uri} (outside the domain layer)');
          }
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });
  });

  group('data access goes through repository interfaces', () {
    /// `state/data_providers.dart` is the composition root and the only
    /// non-data file allowed to know the drift implementations.
    const compositionRoot = 'state/data_providers.dart';
    final consumers = libFiles.where((f) {
      final r = _rel(f);
      return (r.startsWith('ui/') || r.startsWith('state/')) && r != compositionRoot;
    }).toList();

    test('UI and state never import drift, the database or the drift repositories', () {
      final bad = <String>[];
      for (final f in consumers) {
        for (final i in _imports(f)) {
          final target = _resolveLocal(i);
          final reachesData = i.uri.startsWith('package:drift') ||
              (target != null &&
                  (target.startsWith('core/db/') ||
                      target == 'ledger/ledger_repository.dart' ||
                      target == 'ledger/inbox_ingestor.dart'));
          if (reachesData) bad.add('${i.file} imports ${i.uri}');
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });

    test('repository interfaces live in the domain layer', () {
      final text = File('lib/core/models/repositories.dart').readAsStringSync();
      for (final name in ['Ledger', 'Check', 'UsedReceipt', 'Conflict', 'Settings', 'Lifecycle']) {
        expect(text, contains('abstract interface class ${name}Repository'));
      }
    });
  });
}
