import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injectable platform check so iOS-specific UX copy (such as the Apple
/// *Recently Deleted* 30-day notice) can be deterministically verified in tests.
final isIosPlatformProvider = Provider<bool>((ref) {
  return !kIsWeb && Platform.isIOS;
});
