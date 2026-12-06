class ResidentProfileModel {
  final String id;
  final String fullName;
  final String? phoneNumber;
  final String? email;
  final String? villageId;
  final String? villageName;
  final String? mandal;
  final String? district;
  final String state;
  final double? latitude;
  final double? longitude;
  final String preferredLanguage;
  final List<String> roles;
  final String primaryCrop;
  final double landAcres;
  final String soilType;
  final String waterSource;
  final bool verifiedBadge;
  final String? createdAt;

  const ResidentProfileModel({
    required this.id,
    required this.fullName,
    this.phoneNumber,
    this.email,
    this.villageId,
    this.villageName,
    this.mandal,
    this.district,
    this.state = 'Andhra Pradesh',
    this.latitude,
    this.longitude,
    this.preferredLanguage = 'en',
    this.roles = const ['farmer'],
    this.primaryCrop = 'Paddy',
    this.landAcres = 2.5,
    this.soilType = 'Black Cotton',
    this.waterSource = 'borewell',
    this.verifiedBadge = true,
    this.createdAt,
  });

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'VN';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String get displayLocation {
    final v = (villageName ?? 'Guntur').trim();
    final d = (district ?? 'Guntur').trim();
    if (v.toLowerCase() == d.toLowerCase()) {
      return '$v, Andhra Pradesh';
    }
    return '$v, $d (AP)';
  }

  ResidentProfileModel copyWith({
    String? id,
    String? fullName,
    String? phoneNumber,
    String? email,
    String? villageId,
    String? villageName,
    String? mandal,
    String? district,
    String? state,
    double? latitude,
    double? longitude,
    String? preferredLanguage,
    List<String>? roles,
    String? primaryCrop,
    double? landAcres,
    String? soilType,
    String? waterSource,
    bool? verifiedBadge,
    String? createdAt,
  }) {
    return ResidentProfileModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      villageId: villageId ?? this.villageId,
      villageName: villageName ?? this.villageName,
      mandal: mandal ?? this.mandal,
      district: district ?? this.district,
      state: state ?? this.state,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      roles: roles ?? this.roles,
      primaryCrop: primaryCrop ?? this.primaryCrop,
      landAcres: landAcres ?? this.landAcres,
      soilType: soilType ?? this.soilType,
      waterSource: waterSource ?? this.waterSource,
      verifiedBadge: verifiedBadge ?? this.verifiedBadge,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory ResidentProfileModel.fromJson(Map<String, dynamic> json) {
    return ResidentProfileModel(
      id: json['id']?.toString() ?? 'member_local',
      fullName: json['full_name']?.toString() ?? 'VillageNova Member',
      phoneNumber: json['phone_number']?.toString(),
      email: json['email']?.toString(),
      villageId: json['village_id']?.toString(),
      villageName: json['village_name']?.toString() ?? 'Guntur',
      mandal: json['mandal']?.toString(),
      district: json['district']?.toString() ?? 'Guntur',
      state: json['state']?.toString() ?? 'Andhra Pradesh',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      preferredLanguage: json['preferred_language']?.toString() ?? 'en',
      roles: (json['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const ['farmer'],
      primaryCrop: json['primary_crop']?.toString() ?? 'Paddy',
      landAcres: (json['land_acres'] as num?)?.toDouble() ?? 2.5,
      soilType: json['soil_type']?.toString() ?? 'Black Cotton',
      waterSource: json['water_source']?.toString() ?? 'borewell',
      verifiedBadge: json['verified_badge'] as bool? ?? true,
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'email': email,
      'village_id': villageId,
      'village_name': villageName,
      'mandal': mandal,
      'district': district,
      'state': state,
      'latitude': latitude,
      'longitude': longitude,
      'preferred_language': preferredLanguage,
      'roles': roles,
      'primary_crop': primaryCrop,
      'land_acres': landAcres,
      'soil_type': soilType,
      'water_source': waterSource,
      'verified_badge': verifiedBadge,
      'created_at': createdAt,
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
      tag: json['tag'] as String? ?? 'Farm',
      actionType: json['action_type'] as String? ?? 'log_activity',
      completed: json['completed'] as bool? ?? false,
    );
  }
}

class HomeDashboardModel {
  final String greeting;
  final String residentName;
  final String locationLabel;
  final String? villageId;
  final String villageName;
  final String district;
  final String state;
  final String preferredLanguage;
  final String activeCrop;
  final String weatherHeadline;
  final double temperatureC;
  final String weatherCondition;
  final int humidityPct;
  final double windSpeedKmh;
  final int rainProbPct;
  final double rainfallMm;
  final String sprayAction;
  final String bestSprayWindow;
  final String weatherSource;
  final bool isLiveWeather;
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
    this.villageId,
    this.villageName = 'Guntur',
    this.district = 'Guntur',
    this.state = 'Andhra Pradesh',
    this.preferredLanguage = 'en',
    this.activeCrop = 'Paddy',
    required this.weatherHeadline,
    this.temperatureC = 29.0,
    this.weatherCondition = 'Partly Cloudy',
    this.humidityPct = 62,
    this.windSpeedKmh = 10.0,
    this.rainProbPct = 10,
    required this.rainfallMm,
    this.sprayAction = 'SPRAY_ALLOWED',
    this.bestSprayWindow = 'Today 6:30 AM - 10:00 AM',
    this.weatherSource = 'Open-Meteo Live Forecast Grid',
    this.isLiveWeather = true,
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
      greeting: json['greeting'] as String? ?? 'Welcome',
      residentName: json['resident_name'] as String? ?? 'Member',
      locationLabel: json['location_label'] as String? ?? 'Guntur, AP',
      villageId: json['village_id']?.toString(),
      villageName: json['village_name']?.toString() ?? 'Guntur',
      district: json['district']?.toString() ?? 'Guntur',
      state: json['state']?.toString() ?? 'Andhra Pradesh',
      preferredLanguage: json['preferred_language']?.toString() ?? 'en',
      activeCrop: json['active_crop'] as String? ?? 'Paddy',
      weatherHeadline: weather['headline'] as String? ?? 'Live Weather',
      temperatureC: (weather['temperature_c'] as num?)?.toDouble() ?? 29.0,
      weatherCondition: weather['condition']?.toString() ?? 'Partly Cloudy',
      humidityPct: (weather['humidity_pct'] as num?)?.toInt() ?? 62,
      windSpeedKmh: (weather['wind_speed_kmh'] as num?)?.toDouble() ?? 10.0,
      rainProbPct: (weather['rain_prob_pct'] as num?)?.toInt() ?? 10,
      rainfallMm: (weather['rainfall_mm'] as num?)?.toDouble() ?? 0.0,
      sprayAction: weather['spray_action']?.toString() ?? 'SPRAY_ALLOWED',
      bestSprayWindow: weather['best_spray_window']?.toString() ?? 'Early Morning',
      weatherSource: weather['source']?.toString() ?? 'Open-Meteo Live Forecast Grid',
      isLiveWeather: weather['is_live'] as bool? ?? true,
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
