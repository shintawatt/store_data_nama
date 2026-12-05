import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/prefs.dart';

class DarkModeNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final prefs = ref.read(prefsRepositoryProvider);
    return prefs.getDarkMode();
  }

  Future<void> toggle() async {
    final current = state.value ?? false;
    final next = !current;
    state = AsyncData(next);
    final prefs = ref.read(prefsRepositoryProvider);
    await prefs.setDarkMode(next);
  }
}

final darkModeProvider = AsyncNotifierProvider<DarkModeNotifier, bool>(
  DarkModeNotifier.new,
  retry: (_, __) => null,
);
