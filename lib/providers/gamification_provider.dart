import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/gamification_progress.dart';
import 'history_provider.dart';

final gamificationProvider = Provider<GamificationProgress>((ref) {
  final historyAsync = ref.watch(historyProvider);
  final items = historyAsync.valueOrNull ?? const [];
  return GamificationProgress.fromHistory(items);
});

class NewlyUnlockedBadgesNotifier extends StateNotifier<Set<String>> {
  NewlyUnlockedBadgesNotifier() : super(const {});

  void markBadgeSeen(String badgeId) {
    state = {...state, badgeId};
  }
}

final seenBadgesProvider =
    StateNotifierProvider<NewlyUnlockedBadgesNotifier, Set<String>>((ref) {
  return NewlyUnlockedBadgesNotifier();
});
