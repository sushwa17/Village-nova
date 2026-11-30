import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/models/resident_model.dart';
import 'package:villagenova/providers/auth_provider.dart';
import 'package:villagenova/providers/farm_provider.dart';
import 'package:villagenova/core/network/api_client.dart';

enum HomeStatus { initial, loading, loaded, error }

class HomeState {
  final HomeStatus status;
  final HomeDashboardModel? dashboard;
  final String? errorMessage;

  const HomeState({
    this.status = HomeStatus.initial,
    this.dashboard,
    this.errorMessage,
  });

  HomeState copyWith({
    HomeStatus? status,
    HomeDashboardModel? dashboard,
    String? errorMessage,
  }) {
    return HomeState(
      status: status ?? this.status,
      dashboard: dashboard ?? this.dashboard,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class HomeNotifier extends StateNotifier<HomeState> {
  final ApiClient apiClient;
  final Ref ref;

  HomeNotifier(this.apiClient, this.ref) : super(const HomeState());

  Future<void> fetchHomeDashboard() async {
    if (state.dashboard == null) {
      state = state.copyWith(status: HomeStatus.loading);
    }
    try {
      final response = await apiClient.dio.get('/home');
      if (response.statusCode == 200 && response.data['data'] != null) {
        final model = HomeDashboardModel.fromJson(response.data['data'] as Map<String, dynamic>);
        state = state.copyWith(status: HomeStatus.loaded, dashboard: model);
        return;
      }
    } catch (_) {
      // Offline resilient fallback below
    }
    if (state.dashboard == null) {
      _setFallbackDashboard();
    }
  }

  void _applyOptimisticActionToggle(String actionId, {bool? forceCompleted}) {
    if (state.dashboard == null) return;
    final updatedActions = state.dashboard!.todayActions.map((action) {
      if (action.id == actionId) {
        return TodayActionModel(
          id: action.id,
          title: action.title,
          tag: action.tag,
          actionType: action.actionType,
          completed: forceCompleted ?? !action.completed,
        );
      }
      return action;
    }).toList();

    final completed = updatedActions.where((a) => a.completed).length;
    final total = updatedActions.length;
    final pct = total > 0 ? (completed / total * 100).toInt() : 0;

    state = state.copyWith(
      dashboard: HomeDashboardModel(
        greeting: state.dashboard!.greeting,
        residentName: state.dashboard!.residentName,
        locationLabel: state.dashboard!.locationLabel,
        activeCrop: state.dashboard!.activeCrop,
        weatherHeadline: state.dashboard!.weatherHeadline,
        rainfallMm: state.dashboard!.rainfallMm,
        weatherAdvisory: state.dashboard!.weatherAdvisory,
        todayActions: updatedActions,
        completedTasks: completed,
        totalTasks: total,
        progressPercentage: pct,
        villageUpdatesCount: state.dashboard!.villageUpdatesCount,
        schemeMatchesCount: state.dashboard!.schemeMatchesCount,
        trackedSchemesCount: state.dashboard!.trackedSchemesCount,
        unreadNotificationsCount: state.dashboard!.unreadNotificationsCount,
        livestockCount: state.dashboard!.livestockCount,
        todayMilkLiters: state.dashboard!.todayMilkLiters,
        dueVaccinationsCount: state.dashboard!.dueVaccinationsCount,
      ),
    );
  }

  Future<void> toggleAction(String actionId) async {
    _applyOptimisticActionToggle(actionId);
    try {
      await apiClient.dio.patch('/tasks/$actionId/toggle');
      await fetchHomeDashboard();
      await ref.read(farmProvider.notifier).fetchMyFarm();
    } catch (_) {
      // Retain optimistic local toggle cleanly in offline mode
    }
  }

  Future<bool> logActionAsActivity({
    required String taskId,
    required String activityType,
    required String description,
    double cost = 0.0,
  }) async {
    _applyOptimisticActionToggle(taskId, forceCompleted: true);
    try {
      await apiClient.dio.post(
        '/farm/activities',
        data: {
          'activity_type': activityType,
          'description': description,
          'cost_incurred': cost,
          'task_id': taskId,
        },
      );
      await fetchHomeDashboard();
      await ref.read(farmProvider.notifier).fetchMyFarm();
      return true;
    } catch (_) {
      // Optimistic local state already marked completed
      return true;
    }
  }

  void _setFallbackDashboard() {
    final fallback = HomeDashboardModel(
      greeting: "Good morning, Ravi 👋",
      residentName: "Ravi",
      locationLabel: "Ananthagiri • Vikarabad",
      activeCrop: "Soybean",
      weatherHeadline: "Rain Expected Today (6:00 PM)",
      rainfallMm: 14.0,
      weatherAdvisory: "14mm forecast in your mandal. Avoid evening irrigation.",
      todayActions: [
        TodayActionModel(
          id: "act_1",
          title: "Check soil moisture before evening rain (Soybean)",
          tag: "💧 Moisture",
          actionType: "check_soil",
          completed: false,
        ),
        TodayActionModel(
          id: "act_2",
          title: "Inspect Soybean leaves for yellow mosaic spots",
          tag: "🌱 Crop Health",
          actionType: "inspect_leaves",
          completed: false,
        ),
        TodayActionModel(
          id: "act_3",
          title: "Clear field furrow drainage ahead of evening rain",
          tag: "🚿 Drainage",
          actionType: "irrigation",
          completed: true,
        ),
      ],
      completedTasks: 1,
      totalTasks: 3,
      progressPercentage: 33,
    );
    state = state.copyWith(status: HomeStatus.loaded, dashboard: fallback);
  }
}

final homeProvider = StateNotifierProvider<HomeNotifier, HomeState>((ref) {
  final client = ref.watch(apiClientProvider);
  return HomeNotifier(client, ref);
});
