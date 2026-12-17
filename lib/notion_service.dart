import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Values come from android/local.properties (git-ignored):
///   NOTION_TOKEN=ntn_...
///   NOTION_DATABASE_ID=...
/// At build time android/app/build.gradle.kts reads that file and passes both
/// keys to Dart as dart-defines, so they are compiled into the app here.
/// (local.properties is a file on your computer and isn't on the phone, so it
/// can't be read at runtime.) A --dart-define on the command line overrides it.
const String _notionToken = String.fromEnvironment('NOTION_TOKEN');
const String _notionDatabaseId = String.fromEnvironment('NOTION_DATABASE_ID');

class NotionService {
  static bool get isConfigured =>
      _notionToken.isNotEmpty && _notionDatabaseId.isNotEmpty;

  /// Adds one row to the Battery Log database. Throws on failure.
  static Future<void> logBattery({
    required int level,
    required String state,
    required String device,
    required String source,
  }) async {
    if (!isConfigured) {
      throw StateError(
          'NOTION_TOKEN / NOTION_DATABASE_ID not set. Pass them with --dart-define.');
    }

    final body = {
      'parent': {'database_id': _notionDatabaseId},
      'properties': {
        'Name': {
          'title': [
            {
              'text': {'content': 'Battery $level% ($source)'}
            }
          ]
        },
        'Battery': {'number': level},
        'State': {
          'select': {'name': state}
        },
        'Device': {
          'rich_text': [
            {
              'text': {'content': device}
            }
          ]
        },
        'Time': {
          'date': {'start': _isoWithOffset(DateTime.now())}
        },
      },
    };

    final res = await http
        .post(
          Uri.parse('https://api.notion.com/v1/pages'),
          headers: {
            'Authorization': 'Bearer $_notionToken',
            'Notion-Version': '2022-06-28',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode != 200) {
      throw Exception('Notion ${res.statusCode}: ${res.body}');
    }
    debugPrint('[BatteryLogger] Notion row created ($level%, $state)');
  }

  /// ISO-8601 with the local UTC offset, so Notion shows the phone's local time.
  static String _isoWithOffset(DateTime t) {
    final o = t.timeZoneOffset;
    final sign = o.isNegative ? '-' : '+';
    final h = o.inHours.abs().toString().padLeft(2, '0');
    final m = (o.inMinutes.abs() % 60).toString().padLeft(2, '0');
    final base = t.toIso8601String().split('.').first;
    return '$base$sign$h:$m';
  }
}
