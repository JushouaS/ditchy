import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';

/// Reactive stream of all 7 configurable category TTL rules.
final categoryRulesStreamProvider = StreamProvider<List<CategoryRuleRecord>>((
  ref,
) {
  return ref.watch(categoryRulesDaoProvider).watchAllRules();
});
