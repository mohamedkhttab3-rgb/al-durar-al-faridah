import 'dart:io';

import 'package:al_durar_al_faridah/core/l10n/strings.dart';
import 'package:al_durar_al_faridah/core/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every adhan/iqama sound has a file and an Arabic + English name', () {
    final ar = S.forCode('ar'), en = S.forCode('en');
    for (final k in NotificationService.allSounds) {
      expect(RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(k), isTrue, reason: k);
      expect(File('sounds/$k.mp3').existsSync(), isTrue, reason: 'missing sounds/$k.mp3');
      expect(ar.muezzinName(k), isNot('الأذان'), reason: k);
      expect(en.muezzinName(k), isNot('Adhan'), reason: k);
    }
  });

  test('sounds/ holds exactly the declared sounds (res/raw ids depend on this set)', () {
    final files = Directory('sounds')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.mp3'))
        .map((n) => n.substring(0, n.length - 4))
        .toSet();
    expect(files, NotificationService.allSounds.toSet());
  });
}
