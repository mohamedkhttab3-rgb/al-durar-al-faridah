import 'dart:io';

import 'package:al_durar_al_faridah/core/l10n/strings.dart';
import 'package:al_durar_al_faridah/core/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every adhan/iqama sound has a file and an Arabic + English name', () {
    final ar = S.forCode('ar'), en = S.forCode('en');
    for (final k in NotificationService.allSounds) {
      expect(RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(k), isTrue, reason: k);
      expect(File('assets/sounds/$k.mp3').existsSync(), isTrue, reason: 'missing assets/sounds/$k.mp3');
      expect(ar.muezzinName(k), isNot('الأذان'), reason: k);
      expect(en.muezzinName(k), isNot('Adhan'), reason: k);
    }
  });
}
