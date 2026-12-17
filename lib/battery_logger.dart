import 'package:battery_plus/battery_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

import 'notion_service.dart';

/// Reads the battery and writes one row to Notion.
/// Safe to call from the background isolate (no UI, no app state).
Future<int> captureAndLog({required String source}) async {
  final battery = Battery();
  final level = await battery.batteryLevel;
  final state = _stateName(await battery.batteryState);

  String device = 'Android';
  try {
    final info = await DeviceInfoPlugin().androidInfo;
    device = '${info.brand} ${info.model}';
  } catch (e) {
    debugPrint('[BatteryLogger] device info failed: $e');
  }

  await NotionService.logBattery(
    level: level,
    state: state,
    device: device,
    source: source,
  );
  return level;
}

String _stateName(BatteryState s) {
  switch (s) {
    case BatteryState.charging:
    case BatteryState.connectedNotCharging:
      return 'charging';
    case BatteryState.discharging:
      return 'discharging';
    case BatteryState.full:
      return 'full';
    default:
      return 'unknown';
  }
}
