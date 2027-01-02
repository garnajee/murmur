import 'dart:convert';
import 'dart:io';

import 'package:cleanvoice_ai/core/i18n.dart';
import 'package:cleanvoice_ai/core/native/cleanvoice_bridge.dart';
import 'package:cleanvoice_ai/features/models/data/model_repository.dart';
import 'package:cleanvoice_ai/features/models/domain/model_definition.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Bridge extends CleanVoiceBridge {
  _Bridge(this.root);
  final String root;
  @override
  Future<String?> modelRoot() async => root;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('labels switch by device locale and do not rewrite unknown content', () {
    expect(tr('Settings', french: true), 'Réglages');
    expect(tr('Settings', french: false), 'Settings');
    expect(
      tr('Je pense, je pense que oui.', french: true),
      'Je pense, je pense que oui.',
    );
  });
  testWidgets('transcript display explicitly bypasses interface translations',
      (tester) async {
    // A spoken word may itself be an interface label: it must remain intact.
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: MurmurText('Settings', translate: false),
      ),
    );
    expect(find.text('Settings'), findsOneWidget);
  });
  test(
      'official catalog uses pinned revision, checksums and safe pack filenames',
      () async {
    final root = await Directory.systemTemp.createTemp('murmur-catalog-');
    final previous = ModelCatalog.tinyPacks;
    final revision = 'a' * 40;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/TinyASR')) {
        return http.Response(jsonEncode({'sha': revision}), 200);
      }
      expect(request.url.path, contains('/$revision/models'));
      return http.Response(
        jsonEncode([
          {
            'path': 'models/fr-de.tzf.gz',
            'size': 32274593,
            'lfs': {'oid': 'b' * 64},
          },
          {
            'path': 'models/evil.tzf.gz',
            'size': 50,
            'lfs': {'oid': 'no-checksum'},
          },
        ]),
        200,
      );
    });
    try {
      final repository = ModelRepository(_Bridge(root.path), client: client);
      await repository.loadCatalog(online: true);
      expect(ModelCatalog.tinyPacks, hasLength(1));
      expect(ModelCatalog.tinyPacks.single.languages, ['fr', 'de']);
      expect(
        ModelCatalog.tinyPacks.single.downloadUri.path,
        contains('/resolve/$revision/'),
      );
      ModelCatalog.tinyPacks = [];
      await repository.loadCatalog();
      expect(ModelCatalog.tinyPacks.single.fileName, 'fr-de.tzf.gz');
    } finally {
      ModelCatalog.tinyPacks = previous;
      client.close();
      await root.delete(recursive: true);
    }
  });
}
