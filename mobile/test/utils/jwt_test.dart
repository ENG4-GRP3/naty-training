import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:training/utils/jwt.dart';

String tokenWithPayload(Map<String, dynamic> payload) {
  String segment(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${segment({'alg': 'HS256'})}.${segment(payload)}.signature';
}

void main() {
  test('reads the roles claim the backend issues', () {
    final token = tokenWithPayload({
      'sub': 'naty',
      'roles': ['ADMIN', 'SUPERVISOR'],
    });

    expect(Jwt.rolesOf(token), ['ADMIN', 'SUPERVISOR']);
  });

  test('accepts a single-string roles claim', () {
    expect(Jwt.rolesOf(tokenWithPayload({'roles': 'ADMIN'})), ['ADMIN']);
  });

  test('yields nothing for a token with no roles claim', () {
    expect(Jwt.rolesOf(tokenWithPayload({'sub': 'naty'})), isEmpty);
  });

  test('never throws on a malformed token', () {
    expect(Jwt.rolesOf('not-a-jwt'), isEmpty);
    expect(Jwt.rolesOf('a.b.c'), isEmpty);
    expect(Jwt.decodePayload(''), isEmpty);
  });
}
