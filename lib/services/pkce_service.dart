import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PkcePair {
  const PkcePair({
    required this.codeVerifier,
    required this.codeChallenge,
    this.method = 'S256',
  });

  final String codeVerifier;
  final String codeChallenge;
  final String method;
}

class PkceService {
  static const _allowedChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  const PkceService();

  String generateCodeVerifier({int length = 64, Random? random}) {
    final source = random ?? Random.secure();
    final values = List<int>.generate(length, (_) => source.nextInt(_allowedChars.length));
    return values.map((idx) => _allowedChars[idx]).join();
  }

  String generateCodeChallenge(String codeVerifier) {
    final digest = sha256.convert(utf8.encode(codeVerifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  PkcePair generatePair({int verifierLength = 64, Random? random}) {
    final verifier = generateCodeVerifier(length: verifierLength, random: random);
    return PkcePair(
      codeVerifier: verifier,
      codeChallenge: generateCodeChallenge(verifier),
    );
  }
}
