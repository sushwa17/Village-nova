class ResidentProfileModel {
  final String id;
  final String fullName;
  final String? phoneNumber;
  final String? villageName;
  final String preferredLanguage;
  final List<String> roles;
  final bool verifiedBadge;

  const ResidentProfileModel({
    required this.id,
    required this.fullName,
    this.phoneNumber,
    this.villageName,
    required this.preferredLanguage,
    required this.roles,
    this.verifiedBadge = false,
  });

  factory ResidentProfileModel.fromJson(Map<String, dynamic> json) {
    return ResidentProfileModel(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      phoneNumber: json['phone_number'] as String?,
      villageName: json['village_name'] as String?,
      preferredLanguage: json['preferred_language'] as String? ?? 'en',
      roles: (json['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? ['farmer'],
      verifiedBadge: json['verified_badge'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'village_name': villageName,
      'preferred_language': preferredLanguage,
      'roles': roles,
      'verified_badge': verifiedBadge,
    };
  }
}

class TodayActionModel {
  final String id;
  final String title;
  final String tag;
  final String actionType;
  bool completed;

  TodayActionModel({
    required this.id,
    required this.title,
    required this.tag,
    required this.actionType,
    this.completed = false,
  });

  factory TodayActionModel.fromJson(Map<String, dynamic> json) {
    return TodayActionModel(
      id: json['id'] as String,
      title: json['title'] as String,
      tag: json['tag'] as String? ?? '🌾 Farm',
      actionType: json['action_type'] as String? ?? 'log_activity',
      completed: json['completed'] as bool? ?? false,
    );
  }
}

class HomeDashboardModel {
  final String greeting;
  final String residentName;
  final String locationLabel;
  final String activeCrop;
  final String weatherHeadline;
  final double rainfallMm;
  final String weatherAdvisory;
  final List<TodayActionModel> todayActions;
  final int completedTasks;
  final int totalTasks;
  final int progressPercentage;
  final int villageUpdatesCount;
  final int schemeMatchesCount;
  final int trackedSchemesCount;
  final int unreadNotificationsCount;
  final int livestockCount;
  final double todayMilkLiters;
  final int dueVaccinationsCount;
  final int scholarshipMatchesCount;
  final int studyStreakDays;
  final int completedStudyMilestones;
  final int totalStudyMilestones;

  const HomeDashboardModel({
    required this.greeting,
    required this.residentName,
    required this.locationLabel,
    this.activeCrop = 'Soybean',
    required this.weatherHeadline,
    required this.rainfallMm,
    required this.weatherAdvisory,
    required this.todayActions,
    required this.completedTasks,
    required this.totalTasks,
    required this.progressPercentage,
    this.villageUpdatesCount = 4,
    this.schemeMatchesCount = 9,
    this.trackedSchemesCount = 1,
    this.unreadNotificationsCount = 3,
    this.livestockCount = 2,
    this.todayMilkLiters = 8.8,
    this.dueVaccinationsCount = 1,
    this.scholarshipMatchesCount = 6,
    this.studyStreakDays = 3,
    this.completedStudyMilestones = 1,
    this.totalStudyMilestones = 4,
  });

  factory HomeDashboardModel.fromJson(Map<String, dynamic> json) {
    final weather = json['weather'] as Map<String, dynamic>? ?? {};
    final progress = json['progress'] as Map<String, dynamic>? ?? {};
    final actionsList = (json['today_actions'] as List<dynamic>?)
            ?.map((e) => TodayActionModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return HomeDashboardModel(
      greeting: json['greeting'] as String? ?? 'Good morning 👋',
      residentName: json['resident_name'] as String? ?? 'Resident',
      locationLabel: json['location_label'] as String? ?? 'Village',
      activeCrop: json['active_crop'] as String? ?? 'Soybean',
      weatherHeadline: weather['headline'] as String? ?? 'Clear Weather',
      rainfallMm: (weather['rainfall_mm'] as num?)?.toDouble() ?? 0.0,
      weatherAdvisory: weather['advisory'] as String? ?? '',
      todayActions: actionsList,
      completedTasks: progress['completed'] as int? ?? 1,
      totalTasks: progress['total'] as int? ?? 3,
      progressPercentage: progress['percentage'] as int? ?? 33,
      villageUpdatesCount: json['village_updates_count'] as int? ?? 4,
      schemeMatchesCount: json['scheme_matches_count'] as int? ?? 9,
      trackedSchemesCount: json['tracked_schemes_count'] as int? ?? 1,
      unreadNotificationsCount: json['unread_notifications_count'] as int? ?? 3,
      livestockCount: json['livestock_count'] as int? ?? 2,
      todayMilkLiters: (json['today_milk_liters'] as num?)?.toDouble() ?? 8.8,
      dueVaccinationsCount: json['due_vaccinations_count'] as int? ?? 1,
      scholarshipMatchesCount: json['scholarship_matches_count'] as int? ?? 6,
      studyStreakDays: json['study_streak_days'] as int? ?? 3,
      completedStudyMilestones: json['completed_study_milestones'] as int? ?? 1,
      totalStudyMilestones: json['total_study_milestones'] as int? ?? 4,
    );
  }
}
