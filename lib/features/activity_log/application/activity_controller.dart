import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/activity_repository.dart';

class ActivityState {
  const ActivityState({required this.filter, required this.items, required this.nextCursor, this.loadingMore = false});

  final ActivityFilter filter;
  final List<ActivityItem> items;
  final String? nextCursor;
  final bool loadingMore;

  bool get hasMore => nextCursor != null;
}

/// Riwayat aktivitas: aksi otomatis vs disetujui vs ditolak (AGENTS.md §9.2 butir 9).
class ActivityController extends AsyncNotifier<ActivityState> {
  ActivityRepository get _repo => ref.read(activityRepositoryProvider);

  ActivityFilter _filter = ActivityFilter.actions;

  @override
  Future<ActivityState> build() async {
    if (ref.watch(currentUserProvider) == null) {
      return ActivityState(filter: _filter, items: const [], nextCursor: null);
    }
    final page = await _repo.list(filter: _filter);
    return ActivityState(filter: _filter, items: page.items, nextCursor: page.nextCursor);
  }

  Future<void> setFilter(ActivityFilter filter) async {
    if (filter == _filter && state.hasValue) return;
    _filter = filter;
    state = const AsyncLoading();
    ref.invalidateSelf();
    await future;
  }

  /// Halaman berikutnya. Gagal → item yang sudah ada tetap tampil.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(ActivityState(filter: current.filter, items: current.items, nextCursor: current.nextCursor, loadingMore: true));
    try {
      final page = await _repo.list(filter: current.filter, before: current.nextCursor);
      state = AsyncData(ActivityState(filter: current.filter, items: [...current.items, ...page.items], nextCursor: page.nextCursor));
    } catch (_) {
      state = AsyncData(current);
      rethrow;
    }
  }
}

final activityProvider = AsyncNotifierProvider<ActivityController, ActivityState>(ActivityController.new);
