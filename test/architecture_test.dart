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
  'core/tracking.dart',
  'actions/',
  'check/check_evaluator.dart',
  'check/check_flow.dart',
  'check/generic_extractor.dart',
  'check/notification_look.dart',
  'check/receipt_reader.dart',
  'check/receipt_rows.dart',
  'matcher/',
  // Screenshot OCR: everything except the ML Kit engine and the asset loader.
  'check/image_hash.dart',
  'check/ocr_engine.dart',
  'check/receipt_extractor.dart',
  'check/receipt_rules.dart',
  'check/receipt_time.dart',
  'check/screenshot_reader.dart',
  // Licensing logic. license_client.dart (network) and secure_secret_store.dart
  // (platform storage) are the only billing files outside the domain layer.
  'billing/device_key.dart',
  'billing/install_id.dart',
  'billing/license_api.dart',
  'billing/license_config.dart',
  'billing/license_manager.dart',
  'billing/plan_gate.dart',
  'billing/plan_token.dart',
  'billing/secret_store.dart',
  'billing/trusted_clock.dart',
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

  group('licensing is isolated and is the only networking (PRD 4, 12.6, 13)', () {
    const client = 'billing/license_client.dart';

    test('only license_client.dart uses the network, and it sends only {key|deviceKey, installId}', () {
      final networking = RegExp(
        r'HttpClient|HttpOverrides|WebSocket|Socket\.connect|RawSocket|package:http/|package:dio|package:web_socket',
      );
      final bad = <String>[];
      for (final f in libFiles) {
        final r = _rel(f);
        // The opt-in agent planner sends masked facts only.
        if (r != client &&
            r != 'agent/gemini_planner.dart' &&
            networking.hasMatch(f.readAsStringSync())) {
          bad.add(r);
        }
      }
      expect(bad, isEmpty, reason: 'networking outside $client: ${bad.join(', ')}');

      final source = File('lib/$client').readAsStringSync();
      final bodies = RegExp(r'jsonEncode\(\{([^}]*)\}\)')
          .allMatches(source)
          .map((m) => m.group(1)!.replaceAll(RegExp(r'\s'), ''))
          .toList();
      expect(bodies, [
        "'key':key,'installId':installId", // activate
        "'key':key,'installId':installId", // refresh
        "'deviceKey':deviceKey,'installId':installId", // free check
      ]);
      expect(source, contains("_base.scheme != 'https'"));
    });

    test('lib/billing imports nothing from ledger, check, matcher, demo or the database', () {
      final bad = <String>[];
      for (final f in libFiles.where((f) => _rel(f).startsWith('billing/'))) {
        for (final i in _imports(f)) {
          final t = _resolveLocal(i);
          if (i.uri.startsWith('package:drift') ||
              (t != null &&
                  (t.startsWith('ledger/') ||
                      t.startsWith('check/') ||
                      t.startsWith('matcher/') ||
                      t.startsWith('demo/') ||
                      t.startsWith('core/db/')))) {
            bad.add('${i.file} imports ${i.uri}');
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
