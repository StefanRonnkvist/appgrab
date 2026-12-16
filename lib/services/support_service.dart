import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class SupportSubmission {
  const SupportSubmission({
    required this.name,
    required this.email,
    required this.message,
    required this.package,
    required this.version,
    required this.response,
  });

  final String name;
  final String email;
  final String message;
  final String package;
  final String version;
  final String response;

  factory SupportSubmission.fromCsvRow(Map<String, dynamic> row) {
    String pick(List<String> keys) {
      for (final key in keys) {
        final value = row[key];
        if (value != null && value.toString().isNotEmpty) {
          return value.toString();
        }
      }
      return '';
    }

    return SupportSubmission(
      name: pick(<String>['name', 'full_name', 'sender', 'from']),
      email: pick(<String>['email', 'e_mail', 'mail']),
      message: pick(<String>['message', 'inquiry', 'question', 'text']),
      package: pick(<String>['package', 'app_package', 'package_name']),
      version: pick(<String>['version', 'app_version', 'build']),
      response: pick(<String>['response', 'reply', 'answer']),
    );
  }
}

class SupportService {
  const SupportService({
    this.contactUrl = 'https://stefanronnkvist.com/contact.php',
    this.submissionsUrl = 'https://stefanronnkvist.com/submissions.csv',
  });

  final String contactUrl;
  final String submissionsUrl;

  Future<void> openContactPage() async {
    final uri = Uri.parse(contactUrl);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      throw const FormatException('Could not open the contact page.');
    }
  }

  Future<List<SupportSubmission>> fetchSubmissions() async {
    final response = await http.get(Uri.parse(submissionsUrl));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FormatException('Server returned status ${response.statusCode}.');
    }
    final decoded = _parseCsv(response.body);
    if (decoded.isEmpty) {
      return const <SupportSubmission>[];
    }
    return decoded.map(SupportSubmission.fromCsvRow).toList(growable: false);
  }

  List<Map<String, dynamic>> _parseCsv(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      if (char == '"') {
        if (inQuotes && i + 1 < input.length && input[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        row.add(field.toString());
        field.clear();
      } else if ((char == '\n' || char == '\r') && !inQuotes) {
        if (char == '\r' && i + 1 < input.length && input[i + 1] == '\n') {
          i++;
        }
        row.add(field.toString());
        field.clear();
        if (row.any((value) => value.trim().isNotEmpty)) {
          rows.add(row);
        }
        row = <String>[];
      } else {
        field.write(char);
      }
    }
    row.add(field.toString());
    if (row.any((value) => value.trim().isNotEmpty)) {
      rows.add(row);
    }
    if (rows.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    final headers = rows.first
        .map((value) => value.trim().toLowerCase().replaceAll(' ', '_'))
        .toList(growable: false);
    final output = <Map<String, dynamic>>[];
    for (final values in rows.skip(1)) {
      final item = <String, dynamic>{};
      for (var i = 0; i < headers.length; i++) {
        item[headers[i]] = i < values.length ? values[i].trim() : '';
      }
      output.add(item);
    }
    return output;
  }
}

/// Kept separate so the support screen can display raw data safely if needed.
String encodeDebugSupport(List<SupportSubmission> items) {
  return jsonEncode(
    items
        .map(
          (item) => <String, String>{
            'name': item.name,
            'email': item.email,
            'message': item.message,
            'package': item.package,
            'version': item.version,
            'response': item.response,
          },
        )
        .toList(growable: false),
  );
}
