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
        villageId: state.dashboard!.villageId,
        villageName: state.dashboard!.villageName,
        district: state.dashboard!.district,
        state: state.dashboard!.state,
        preferredLanguage: state.dashboard!.preferredLanguage,
        activeCrop: state.dashboard!.activeCrop,
        weatherHeadline: state.dashboard!.weatherHeadline,
        temperatureC: state.dashboard!.temperatureC,
        weatherCondition: state.dashboard!.weatherCondition,
        humidityPct: state.dashboard!.humidityPct,
        windSpeedKmh: state.dashboard!.windSpeedKmh,
        rainProbPct: state.dashboard!.rainProbPct,
        rainfallMm: state.dashboard!.rainfallMm,
        sprayAction: state.dashboard!.sprayAction,
        bestSprayWindow: state.dashboard!.bestSprayWindow,
        weatherSource: state.dashboard!.weatherSource,
        isLiveWeather: state.dashboard!.isLiveWeather,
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
        scholarshipMatchesCount: state.dashboard!.scholarshipMatchesCount,
        studyStreakDays: state.dashboard!.studyStreakDays,
        completedStudyMilestones: state.dashboard!.completedStudyMilestones,
        totalStudyMilestones: state.dashboard!.totalStudyMilestones,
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
    final resident = ref.read(authProvider).resident;
    final name = resident?.fullName ?? 'Member';
    final village = resident?.villageName ?? 'Guntur';
    final district = resident?.district ?? 'Guntur';
    final crop = resident?.primaryCrop ?? 'Paddy';

    final fallback = HomeDashboardModel(
      greeting: 'Welcome, $name',
      residentName: name,
      locationLabel: '$village, $district • $crop',
      villageId: resident?.villageId,
      villageName: village,
      district: district,
      state: 'Andhra Pradesh',
      preferredLanguage: resident?.preferredLanguage ?? 'en',
      activeCrop: crop,
      weatherHeadline: 'Check Live Weather',
      temperatureC: 29.0,
      weatherCondition: 'Connecting to live weather...',
      humidityPct: 60,
      windSpeedKmh: 9.0,
      rainProbPct: 10,
      rainfallMm: 0.0,
      isLiveWeather: false,
      weatherSource: 'Offline cached baseline',
      weatherAdvisory: 'Pull to refresh for live Open-Meteo weather in $village, $district.',
      todayActions: [
        TodayActionModel(
          id: 'act_1',
          title: 'Check soil moisture for $crop in $village',
          tag: 'Moisture',
          actionType: 'check_soil',
          completed: false,
        ),
        TodayActionModel(
          id: 'act_2',
          title: 'Inspect $crop leaves with Leaf Doctor',
          tag: 'Crop Health',
          actionType: 'inspect_leaves',
          completed: false,
        ),
        TodayActionModel(
          id: 'act_3',
          title: 'Review Andhra Pradesh farmer scheme eligibility',
          tag: 'Schemes',
          actionType: 'check_scheme',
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
