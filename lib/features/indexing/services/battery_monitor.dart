import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/services.dart';

/// Abstraction for querying current device battery percentage (`0–100`).
abstract class BatteryMonitor {
  Future<int> getBatteryLevel();
}

/// Production `battery_plus` implementation with safe fallback for simulators
/// or desktops where platform battery sensors are unavailable.
class PlusBatteryMonitor implements BatteryMonitor {
  PlusBatteryMonitor([Battery? battery]) : _battery = battery ?? Battery();

  final Battery _battery;

  @override
  Future<int> getBatteryLevel() async {
    try {
      final level = await _battery.batteryLevel;
      if (level < 0 || level > 100) {
        return 100;
      }
      return level;
    } on PlatformException {
      // Simulators/emulators without battery telemetry should not stall OCR.
      return 100;
    } on MissingPluginException {
      return 100;
    }
  }
}
