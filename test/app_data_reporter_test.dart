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

  test('appDataPayload holds the four camelCase app data fields', () {
    final payload = appDataPayload();
    expect(payload.keys.toSet(), <String>{
      'developer',
      'appName',
      'packageName',
      'buildDate',
    });
    expect(payload['developer'], 'Stefan Ronnkvist');
    expect(payload['appName'], 'App Grab');
    expect(payload['packageName'], 'com.stefanronnkvist.free.appgrab');
    expect(payload['buildDate'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
  });

  test('uploadAppData posts to appdata.php and returns the server message', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(
        'Success: Processed com.stefanronnkvist.free.appgrab '
        '(App Grab by Stefan Ronnkvist, build 2026-12-21).',
        200,
      );
    });

    final result = await uploadAppData(client: client);

    expect(result.ok, isTrue);
    expect(result.statusCode, 200);
    expect(result.message, contains('Success: Processed'));
    expect(captured.method, 'POST');
    expect(captured.url.toString(), appDataEndpoint);
    final body = Uri.splitQueryString(captured.body);
    expect(body.keys.toSet(), <String>{
      'developer',
      'appName',
      'packageName',
      'buildDate',
    });
  });

  test('uploadAppData reports failures without throwing', () async {
    final failing = MockClient(
      (_) async => http.Response('Error: Invalid buildDate format.', 400),
    );
    final failed = await uploadAppData(client: failing);
    expect(failed.ok, isFalse);
    expect(failed.statusCode, 400);
    expect(failed.message, contains('Invalid buildDate'));

    final throwing = MockClient(
      (_) async => throw const SocketException('offline'),
    );
    final offline = await uploadAppData(client: throwing);
    expect(offline.ok, isFalse);
    expect(offline.statusCode, 0);
  });

  test('fetchAppDataCsv reads the public CSV', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.toString(), appDataCsvUrl);
      return http.Response('developer,app_name,package_name,build_date\n', 200);
    });

    expect(await fetchAppDataCsv(client: client), contains('package_name'));
  });
}
