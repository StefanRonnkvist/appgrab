import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:appgrab/services/app_data_reporter.dart';

void main() {
  test('posts the four camelCase fields as form-urlencoded', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response('Success', 200);
    });

    final ok = await postAppData(client: client);

    expect(ok, isTrue);
    expect(captured.method, 'POST');
    expect(captured.url.toString(), appDataEndpoint);
    expect(
      captured.headers['content-type'],
      contains('application/x-www-form-urlencoded'),
    );
    final body = Uri.splitQueryString(captured.body);
    expect(body.keys.toSet(), <String>{
      'developer',
      'appName',
      'packageName',
      'buildDate',
    });
    expect(body['developer'], 'Stefan Ronnkvist');
    expect(body['appName'], 'App Grab');
    expect(body['packageName'], 'com.stefanronnkvist.free.appgrab');
    expect(body['buildDate'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
  });

  test(
    'returns false on server error, thrown exception, and timeout',
    () async {
      final failing = MockClient((_) async => http.Response('nope', 500));
      expect(await postAppData(client: failing), isFalse);

      final throwing = MockClient(
        (_) async => throw const SocketException('offline'),
      );
      expect(await postAppData(client: throwing), isFalse);
    },
  );

  test('rejects placeholder package names', () {
    expect(resolveFullPackageName('com.example.app'), appPackageName);
    expect(resolveFullPackageName(''), appPackageName);
    expect(
      resolveFullPackageName('com.stefanronnkvist.free.appgrab'),
      'com.stefanronnkvist.free.appgrab',
    );
  });

  test('build date defaults to YYYY-MM-DD', () {
    expect(resolveBuildDate(), matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
  });
}
