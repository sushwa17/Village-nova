import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:villagenova/core/network/api_client.dart';
import 'package:villagenova/models/sync_model.dart';
import 'package:villagenova/providers/auth_provider.dart';

const String _kOutboxStorageKey = 'villagenova_offline_outbox_v1';
const String _kHistoryStorageKey = 'villagenova_sync_history_v1';
const String _kLastSyncedKey = 'villagenova_last_synced_iso_v1';

class OfflineSyncState {
  final bool isOfflineMode;
  final bool isSyncing;
  final List<OfflineMutationItem> pendingQueue;
  final List<OfflineMutationItem> syncedHistory;
  final String? lastSyncedIso;
  final SyncBatchSummaryModel? lastBatchSummary;
  final String? statusMessage;

  const OfflineSyncState({
    this.isOfflineMode = false,
    this.isSyncing = false,
    this.pendingQueue = const [],
    this.syncedHistory = const [],
    this.lastSyncedIso,
    this.lastBatchSummary,
    this.statusMessage,
  });

  int get pendingCount => pendingQueue.length;

  OfflineSyncState copyWith({
    bool? isOfflineMode,
    bool? isSyncing,
    List<OfflineMutationItem>? pendingQueue,
    List<OfflineMutationItem>? syncedHistory,
    String? lastSyncedIso,
    SyncBatchSummaryModel? lastBatchSummary,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return OfflineSyncState(
      isOfflineMode: isOfflineMode ?? this.isOfflineMode,
      isSyncing: isSyncing ?? this.isSyncing,
      pendingQueue: pendingQueue ?? this.pendingQueue,
      syncedHistory: syncedHistory ?? this.syncedHistory,
      lastSyncedIso: lastSyncedIso ?? this.lastSyncedIso,
      lastBatchSummary: lastBatchSummary ?? this.lastBatchSummary,
      statusMessage: clearStatusMessage
          ? null
          : (statusMessage ?? this.statusMessage),
    );
  }
}

class OfflineSyncNotifier extends StateNotifier<OfflineSyncState> {
  final ApiClient apiClient;
  final math.Random _rng = math.Random();

  OfflineSyncNotifier(this.apiClient) : super(const OfflineSyncState()) {
    _hydrateFromDisk();
  }

  Future<void> _hydrateFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawQueue = prefs.getString(_kOutboxStorageKey);
      final rawHistory = prefs.getString(_kHistoryStorageKey);
      final lastSync = prefs.getString(_kLastSyncedKey);

      final parsedQueue = <OfflineMutationItem>[];
      if (rawQueue != null && rawQueue.isNotEmpty) {
        final decoded = jsonDecode(rawQueue) as List<dynamic>;
        for (final item in decoded) {
          parsedQueue.add(
            OfflineMutationItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          );
        }
      }

      final parsedHistory = <OfflineMutationItem>[];
      if (rawHistory != null && rawHistory.isNotEmpty) {
        final decoded = jsonDecode(rawHistory) as List<dynamic>;
        for (final item in decoded) {
          parsedHistory.add(
            OfflineMutationItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          );
        }
      }

      if (mounted) {
        state = state.copyWith(
          pendingQueue: parsedQueue,
          syncedHistory: parsedHistory,
          lastSyncedIso: lastSync,
        );
      }
    } catch (_) {
      // Resilient fallback if local storage unavailable
    }
  }

  Future<void> _persistToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kOutboxStorageKey,
        jsonEncode(state.pendingQueue.map((e) => e.toStorageJson()).toList()),
      );
      await prefs.setString(
        _kHistoryStorageKey,
        jsonEncode(
          state.syncedHistory.take(25).map((e) => e.toStorageJson()).toList(),
        ),
      );
      if (state.lastSyncedIso != null) {
        await prefs.setString(_kLastSyncedKey, state.lastSyncedIso!);
      }
    } catch (_) {
      // Safe no-op
    }
  }

  void setOfflineMode(bool offline) {
    state = state.copyWith(
      isOfflineMode: offline,
      statusMessage: offline
          ? 'Offline Field Mode active — actions will save safely on device.'
          : 'Back online! Ready to sync pending records.',
    );
  }

  Future<OfflineMutationItem> enqueueMutation({
    required String mutationType,
    required String displayTitle,
    required Map<String, dynamic> payload,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final id =
        'vn_${DateTime.now().millisecondsSinceEpoch}_${_rng.nextInt(9999)}';
    final item = OfflineMutationItem(
      clientMutationId: id,
      mutationType: mutationType,
      displayTitle: displayTitle,
      payload: payload,
      createdAtIso: nowIso,
      status: 'queued',
    );
    state = state.copyWith(
      pendingQueue: [...state.pendingQueue, item],
      statusMessage: 'Saved locally to Offline Outbox ($displayTitle)',
    );
    await _persistToDisk();
    return item;
  }

  Future<SyncBatchSummaryModel?> syncNow() async {
    if (state.isSyncing) return null;
    if (state.pendingQueue.isEmpty) {
      state = state.copyWith(
        statusMessage: 'Everything is already up to date ✓',
      );
      return null;
    }
    if (state.isOfflineMode) {
      state = state.copyWith(
        statusMessage: 'Turn off Offline Field Mode first to upload queued logs.',
      );
      return null;
    }

    state = state.copyWith(isSyncing: true, clearStatusMessage: true);
    final batchItems = List<OfflineMutationItem>.from(state.pendingQueue);

    try {
      final resp = await apiClient.dio.post(
        '/sync/batch',
        data: {
          'device_id': 'villagenova-flutter-mobile',
          'mutations': batchItems.map((e) => e.toBatchApiJson()).toList(),
        },
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final data = Map<String, dynamic>.from(resp.data['data'] as Map);
        final summary = SyncBatchSummaryModel.fromJson(data);
        final serverResults = (data['results'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        final statusById = <String, String>{};
        for (final r in serverResults) {
          final cid = r['client_mutation_id'] as String? ?? '';
          statusById[cid] = r['status'] as String? ?? 'applied';
        }

        final remaining = <OfflineMutationItem>[];
        final newlySynced = <OfflineMutationItem>[];
        for (final item in batchItems) {
          final st = statusById[item.clientMutationId] ?? 'applied';
          if (st == 'failed') {
            remaining.add(item);
          } else {
            newlySynced.add(
              OfflineMutationItem(
                clientMutationId: item.clientMutationId,
                mutationType: item.mutationType,
                displayTitle: item.displayTitle,
                payload: item.payload,
                createdAtIso: item.createdAtIso,
                status: st,
              ),
            );
          }
        }

        state = state.copyWith(
          isSyncing: false,
          pendingQueue: remaining,
          syncedHistory: [...newlySynced.reversed, ...state.syncedHistory]
              .take(25)
              .toList(),
          lastSyncedIso: summary.syncedAtIso,
          lastBatchSummary: summary,
          statusMessage:
              'Synced ${summary.appliedCount} record(s) cleanly (${summary.duplicateCount} duplicates protected) ✓',
        );
        await _persistToDisk();
        return summary;
      }
    } catch (_) {
      // Keep items safely in local outbox until connectivity returns
    }

    state = state.copyWith(
      isSyncing: false,
      statusMessage:
          'Server unreachable — ${state.pendingQueue.length} item(s) kept safely in local outbox.',
    );
    return null;
  }
}

final offlineSyncProvider =
    StateNotifierProvider<OfflineSyncNotifier, OfflineSyncState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OfflineSyncNotifier(apiClient);
});
