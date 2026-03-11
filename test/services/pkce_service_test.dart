import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kcoin_admin/services/pkce_service.dart';

void main() {
  group('PkceService', () {
    const service = PkceService();

    test('generates a verifier with the requested length', () {
      final verifier = service.generateCodeVerifier(length: 64, random: Random(1));

      expect(verifier, hasLength(64));
      expect(RegExp(r'^[A-Za-z0-9\-._~]+$').hasMatch('$verifier'), isTrue);
    });

    test('generates the RFC7636 S256 challenge', () {
      const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';

      expect(
        service.generateCodeChallenge(verifier),
        'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
      );
    });

    test('generates a full pair using S256', () {
      final pair = service.generatePair(random: Random(2));

      expect(pair.method, 'S256');
      expect(pair.codeVerifier, isNotEmpty);
      expect(pair.codeChallenge, service.generateCodeChallenge(pair.codeVerifier));
    });
  });
}
