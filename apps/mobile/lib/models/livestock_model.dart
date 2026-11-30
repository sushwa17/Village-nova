class VaccinationScheduleItemModel {
  final String id;
  final String livestockId;
  final String animalName;
  final String species;
  final String vaccineCode;
  final String vaccineName;
  final String diseaseProtected;
  final String recommendedWindow;
  final String dueDate;
  final int daysUntilDue;
  final String status; // overdue, due_soon, upcoming
  final bool isFreeNadcp;
  final String administrationNotes;

  const VaccinationScheduleItemModel({
    required this.id,
    required this.livestockId,
    required this.animalName,
    this.species = 'buffalo',
    required this.vaccineCode,
    required this.vaccineName,
    required this.diseaseProtected,
    required this.recommendedWindow,
    required this.dueDate,
    required this.daysUntilDue,
    required this.status,
    this.isFreeNadcp = true,
    required this.administrationNotes,
  });

  factory VaccinationScheduleItemModel.fromJson(Map<String, dynamic> json) {
    return VaccinationScheduleItemModel(
      id: json['id'] as String? ?? '',
      livestockId: json['livestock_id'] as String? ?? '',
      animalName: json['animal_name'] as String? ?? '',
      species: json['species'] as String? ?? 'buffalo',
      vaccineCode: json['vaccine_code'] as String? ?? '',
      vaccineName: json['vaccine_name'] as String? ?? '',
      diseaseProtected: json['disease_protected'] as String? ?? '',
      recommendedWindow: json['recommended_window'] as String? ?? '',
      dueDate: json['due_date'] as String? ?? '',
      daysUntilDue: json['days_until_due'] as int? ?? 0,
      status: json['status'] as String? ?? 'upcoming',
      isFreeNadcp: json['is_free_nadcp'] as bool? ?? true,
      administrationNotes: json['administration_notes'] as String? ?? '',
    );
  }
}

class MilkYieldEntryModel {
  final String id;
  final String livestockId;
  final String animalName;
  final String species;
  final double milkLiters;
  final double? fatPercentage;
  final String milkingSession;
  final double estimatedPayoutInr;
  final String recordedAt;
  final String? notes;

  const MilkYieldEntryModel({
    required this.id,
    required this.livestockId,
    required this.animalName,
    required this.species,
    required this.milkLiters,
    this.fatPercentage,
    required this.milkingSession,
    required this.estimatedPayoutInr,
    required this.recordedAt,
    this.notes,
  });

  factory MilkYieldEntryModel.fromJson(Map<String, dynamic> json) {
    return MilkYieldEntryModel(
      id: json['id'] as String? ?? '',
      livestockId: json['livestock_id'] as String? ?? '',
      animalName: json['animal_name'] as String? ?? '',
      species: json['species'] as String? ?? 'buffalo',
      milkLiters: (json['milk_liters'] as num?)?.toDouble() ?? 0.0,
      fatPercentage: (json['fat_percentage'] as num?)?.toDouble(),
      milkingSession: json['milking_session'] as String? ?? 'morning',
      estimatedPayoutInr:
          (json['estimated_payout_inr'] as num?)?.toDouble() ?? 0.0,
      recordedAt: json['recorded_at'] as String? ?? '',
      notes: json['notes'] as String?,
    );
  }
}

class LivestockAnimalModel {
  final String id;
  final String animalName;
  final String tagNumber;
  final String species;
  final String breed;
  final int ageMonths;
  final double? weightKg;
  final String lactationStage;
  final double dailyMilkTargetLiters;
  final double todayMilkLiters;
  final String healthStatus;
  final String? nextVaccineName;
  final String? nextVaccineDueDate;
  final String? nextVaccineStatus;
  final String? notes;

  const LivestockAnimalModel({
    required this.id,
    required this.animalName,
    this.tagNumber = '',
    required this.species,
    required this.breed,
    required this.ageMonths,
    this.weightKg,
    required this.lactationStage,
    required this.dailyMilkTargetLiters,
    required this.todayMilkLiters,
    required this.healthStatus,
    this.nextVaccineName,
    this.nextVaccineDueDate,
    this.nextVaccineStatus,
    this.notes,
  });

  factory LivestockAnimalModel.fromJson(Map<String, dynamic> json) {
    return LivestockAnimalModel(
      id: json['id'] as String? ?? '',
      animalName: json['animal_name'] as String? ?? '',
      tagNumber: json['tag_number'] as String? ?? '',
      species: json['species'] as String? ?? 'buffalo',
      breed: json['breed'] as String? ?? 'Murrah',
      ageMonths: json['age_months'] as int? ?? 36,
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      lactationStage: json['lactation_stage'] as String? ?? 'milking',
      dailyMilkTargetLiters:
          (json['daily_milk_target_liters'] as num?)?.toDouble() ?? 0.0,
      todayMilkLiters: (json['today_milk_liters'] as num?)?.toDouble() ?? 0.0,
      healthStatus: json['health_status'] as String? ?? 'healthy',
      nextVaccineName: json['next_vaccine_name'] as String?,
      nextVaccineDueDate: json['next_vaccine_due_date'] as String?,
      nextVaccineStatus: json['next_vaccine_status'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

class LivestockDashboardModel {
  final int herdSize;
  final int milkingAnimalsCount;
  final double todayTotalMilkLiters;
  final double weeklyMilkLiters;
  final double estimatedDailyDairyIncomeInr;
  final int dueVaccinationsCount;
  final String vetHelpline;
  final String seasonalFeedSummary;
  final List<LivestockAnimalModel> animals;
  final List<VaccinationScheduleItemModel> vaccinationSchedule;
  final List<MilkYieldEntryModel> recentMilkLogs;

  const LivestockDashboardModel({
    required this.herdSize,
    required this.milkingAnimalsCount,
    required this.todayTotalMilkLiters,
    required this.weeklyMilkLiters,
    required this.estimatedDailyDairyIncomeInr,
    required this.dueVaccinationsCount,
    this.vetHelpline = '1962',
    required this.seasonalFeedSummary,
    this.animals = const [],
    this.vaccinationSchedule = const [],
    this.recentMilkLogs = const [],
  });

  factory LivestockDashboardModel.fromJson(Map<String, dynamic> json) {
    return LivestockDashboardModel(
      herdSize: json['herd_size'] as int? ?? 0,
      milkingAnimalsCount: json['milking_animals_count'] as int? ?? 0,
      todayTotalMilkLiters:
          (json['today_total_milk_liters'] as num?)?.toDouble() ?? 0.0,
      weeklyMilkLiters: (json['weekly_milk_liters'] as num?)?.toDouble() ?? 0.0,
      estimatedDailyDairyIncomeInr:
          (json['estimated_daily_dairy_income_inr'] as num?)?.toDouble() ?? 0.0,
      dueVaccinationsCount: json['due_vaccinations_count'] as int? ?? 0,
      vetHelpline: json['vet_helpline'] as String? ?? '1962',
      seasonalFeedSummary: json['seasonal_feed_summary'] as String? ?? '',
      animals: (json['animals'] as List<dynamic>? ?? [])
          .map((e) => LivestockAnimalModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      vaccinationSchedule:
          (json['vaccination_schedule'] as List<dynamic>? ?? [])
              .map((e) => VaccinationScheduleItemModel.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ))
              .toList(),
      recentMilkLogs: (json['recent_milk_logs'] as List<dynamic>? ?? [])
          .map((e) => MilkYieldEntryModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
