import 'package:battery_per/notion_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Notion is not configured without --dart-define values', () {
    expect(NotionService.isConfigured, isFalse);
  });
}
