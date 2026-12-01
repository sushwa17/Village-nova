class EducationProfileModel {
  final String residentId;
  final String learnerName;
  final String gradeLevel;
  final String gradeLabel;
  final String targetGoal;
  final int familyIncomeInr;
  final bool isGirlStudent;
  final String preferredLanguage;
  final int studyStreakDays;
  final int totalXp;

  const EducationProfileModel({
    required this.residentId,
    required this.learnerName,
    required this.gradeLevel,
    required this.gradeLabel,
    required this.targetGoal,
    required this.familyIncomeInr,
    required this.isGirlStudent,
    required this.preferredLanguage,
    required this.studyStreakDays,
    required this.totalXp,
  });

  factory EducationProfileModel.fromJson(Map<String, dynamic> json) {
    return EducationProfileModel(
      residentId: json['resident_id'] as String? ?? 'demo',
      learnerName: json['learner_name'] as String? ?? 'Ravi (Youth / Student)',
      gradeLevel: json['grade_level'] as String? ?? 'inter_12',
      gradeLabel: json['grade_label'] as String? ?? 'Inter / Class 12',
      targetGoal: json['target_goal'] as String? ??
          'PJTSAU Agri-Polytechnic & Government Scholarships',
      familyIncomeInr: (json['family_income_inr'] as num?)?.toInt() ?? 150000,
      isGirlStudent: json['is_girl_student'] as bool? ?? false,
      preferredLanguage: json['preferred_language'] as String? ?? 'te',
      studyStreakDays: (json['study_streak_days'] as num?)?.toInt() ?? 3,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 120,
    );
  }
}

class ScholarshipItemModel {
  final String code;
  final String title;
  final String titleTe;
  final String provider;
  final String category;
  final String benefitLabel;
  final int benefitInr;
  final String deadlineLabel;
  final int daysLeft;
  final int eligibilityMatchScore;
  final bool isEligible;
  final List<String> matchReasons;
  final List<String> requiredDocuments;
  final String officialUrl;
  final bool isBookmarked;
  final bool reminderScheduled;

  const ScholarshipItemModel({
    required this.code,
    required this.title,
    required this.titleTe,
    required this.provider,
    required this.category,
    required this.benefitLabel,
    required this.benefitInr,
    required this.deadlineLabel,
    required this.daysLeft,
    required this.eligibilityMatchScore,
    required this.isEligible,
    required this.matchReasons,
    required this.requiredDocuments,
    required this.officialUrl,
    required this.isBookmarked,
    required this.reminderScheduled,
  });

  factory ScholarshipItemModel.fromJson(Map<String, dynamic> json) {
    return ScholarshipItemModel(
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      titleTe: json['title_te'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      category: json['category'] as String? ?? 'merit',
      benefitLabel: json['benefit_label'] as String? ?? '',
      benefitInr: (json['benefit_inr'] as num?)?.toInt() ?? 0,
      deadlineLabel: json['deadline_label'] as String? ?? '',
      daysLeft: (json['days_left'] as num?)?.toInt() ?? 30,
      eligibilityMatchScore:
          (json['eligibility_match_score'] as num?)?.toInt() ?? 80,
      isEligible: json['is_eligible'] as bool? ?? true,
      matchReasons: (json['match_reasons'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      requiredDocuments: (json['required_documents'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      officialUrl: json['official_url'] as String? ?? '',
      isBookmarked: json['is_bookmarked'] as bool? ?? false,
      reminderScheduled: json['reminder_scheduled'] as bool? ?? false,
    );
  }
}

class CareerTrackItemModel {
  final String code;
  final String title;
  final String titleTe;
  final String category;
  final String durationLabel;
  final String feeOrStipend;
  final String provider;
  final String nextIntakeLabel;
  final List<String> highlights;
  final String officialUrl;

  const CareerTrackItemModel({
    required this.code,
    required this.title,
    required this.titleTe,
    required this.category,
    required this.durationLabel,
    required this.feeOrStipend,
    required this.provider,
    required this.nextIntakeLabel,
    required this.highlights,
    required this.officialUrl,
  });

  factory CareerTrackItemModel.fromJson(Map<String, dynamic> json) {
    return CareerTrackItemModel(
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      titleTe: json['title_te'] as String? ?? '',
      category: json['category'] as String? ?? 'agri_polytechnic',
      durationLabel: json['duration_label'] as String? ?? '',
      feeOrStipend: json['fee_or_stipend'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      nextIntakeLabel: json['next_intake_label'] as String? ?? '',
      highlights: (json['highlights'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      officialUrl: json['official_url'] as String? ?? '',
    );
  }
}

class LearningMilestoneModel {
  final String id;
  final String trackCode;
  final String title;
  final String titleTe;
  final String category;
  final int estimatedMinutes;
  final int xpReward;
  final bool completed;

  const LearningMilestoneModel({
    required this.id,
    required this.trackCode,
    required this.title,
    required this.titleTe,
    required this.category,
    required this.estimatedMinutes,
    required this.xpReward,
    required this.completed,
  });

  factory LearningMilestoneModel.fromJson(Map<String, dynamic> json) {
    return LearningMilestoneModel(
      id: json['id'] as String? ?? '',
      trackCode: json['track_code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      titleTe: json['title_te'] as String? ?? '',
      category: json['category'] as String? ?? '',
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 10,
      xpReward: (json['xp_reward'] as num?)?.toInt() ?? 25,
      completed: json['completed'] as bool? ?? false,
    );
  }
}

class QuizQuestionModel {
  final String id;
  final String subject;
  final String questionEn;
  final String questionTe;
  final List<String> optionsEn;
  final List<String> optionsTe;

  const QuizQuestionModel({
    required this.id,
    required this.subject,
    required this.questionEn,
    required this.questionTe,
    required this.optionsEn,
    required this.optionsTe,
  });

  factory QuizQuestionModel.fromJson(Map<String, dynamic> json) {
    return QuizQuestionModel(
      id: json['id'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      questionEn: json['question_en'] as String? ?? '',
      questionTe: json['question_te'] as String? ?? '',
      optionsEn: (json['options_en'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      optionsTe: (json['options_te'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

class QuizQuestionFeedbackModel {
  final String questionId;
  final int chosenIndex;
  final int correctIndex;
  final bool isCorrect;
  final String explanationEn;
  final String explanationTe;

  const QuizQuestionFeedbackModel({
    required this.questionId,
    required this.chosenIndex,
    required this.correctIndex,
    required this.isCorrect,
    required this.explanationEn,
    required this.explanationTe,
  });

  factory QuizQuestionFeedbackModel.fromJson(Map<String, dynamic> json) {
    return QuizQuestionFeedbackModel(
      questionId: json['question_id'] as String? ?? '',
      chosenIndex: (json['chosen_index'] as num?)?.toInt() ?? -1,
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      isCorrect: json['is_correct'] as bool? ?? false,
      explanationEn: json['explanation_en'] as String? ?? '',
      explanationTe: json['explanation_te'] as String? ?? '',
    );
  }
}

class QuizSubmitResultModel {
  final int score;
  final int totalQuestions;
  final int percentage;
  final int xpEarned;
  final int totalXp;
  final int studyStreakDays;
  final String encouragementEn;
  final String encouragementTe;
  final List<QuizQuestionFeedbackModel> feedback;

  const QuizSubmitResultModel({
    required this.score,
    required this.totalQuestions,
    required this.percentage,
    required this.xpEarned,
    required this.totalXp,
    required this.studyStreakDays,
    required this.encouragementEn,
    required this.encouragementTe,
    required this.feedback,
  });

  factory QuizSubmitResultModel.fromJson(Map<String, dynamic> json) {
    return QuizSubmitResultModel(
      score: (json['score'] as num?)?.toInt() ?? 0,
      totalQuestions: (json['total_questions'] as num?)?.toInt() ?? 3,
      percentage: (json['percentage'] as num?)?.toInt() ?? 0,
      xpEarned: (json['xp_earned'] as num?)?.toInt() ?? 0,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 120,
      studyStreakDays: (json['study_streak_days'] as num?)?.toInt() ?? 3,
      encouragementEn: json['encouragement_en'] as String? ?? '',
      encouragementTe: json['encouragement_te'] as String? ?? '',
      feedback: (json['feedback'] as List<dynamic>?)
              ?.map(
                (e) => QuizQuestionFeedbackModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const [],
    );
  }
}

class EducationDashboardModel {
  final EducationProfileModel profile;
  final List<ScholarshipItemModel> matchedScholarships;
  final int eligibleScholarshipsCount;
  final int bookmarkedCount;
  final List<CareerTrackItemModel> careerTracks;
  final List<LearningMilestoneModel> studyMilestones;
  final int completedMilestonesCount;
  final int totalMilestonesCount;
  final int milestoneProgressPct;
  final List<QuizQuestionModel> dailyQuiz;
  final int? latestQuizScorePct;
  final String mentorTipEn;
  final String mentorTipTe;

  const EducationDashboardModel({
    required this.profile,
    required this.matchedScholarships,
    required this.eligibleScholarshipsCount,
    required this.bookmarkedCount,
    required this.careerTracks,
    required this.studyMilestones,
    required this.completedMilestonesCount,
    required this.totalMilestonesCount,
    required this.milestoneProgressPct,
    required this.dailyQuiz,
    this.latestQuizScorePct,
    required this.mentorTipEn,
    required this.mentorTipTe,
  });

  factory EducationDashboardModel.fromJson(Map<String, dynamic> json) {
    return EducationDashboardModel(
      profile: EducationProfileModel.fromJson(
        Map<String, dynamic>.from(json['profile'] as Map? ?? {}),
      ),
      matchedScholarships: (json['matched_scholarships'] as List<dynamic>?)
              ?.map(
                (e) => ScholarshipItemModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const [],
      eligibleScholarshipsCount:
          (json['eligible_scholarships_count'] as num?)?.toInt() ?? 0,
      bookmarkedCount: (json['bookmarked_count'] as num?)?.toInt() ?? 0,
      careerTracks: (json['career_tracks'] as List<dynamic>?)
              ?.map(
                (e) => CareerTrackItemModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const [],
      studyMilestones: (json['study_milestones'] as List<dynamic>?)
              ?.map(
                (e) => LearningMilestoneModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const [],
      completedMilestonesCount:
          (json['completed_milestones_count'] as num?)?.toInt() ?? 0,
      totalMilestonesCount:
          (json['total_milestones_count'] as num?)?.toInt() ?? 0,
      milestoneProgressPct:
          (json['milestone_progress_pct'] as num?)?.toInt() ?? 0,
      dailyQuiz: (json['daily_quiz'] as List<dynamic>?)
              ?.map(
                (e) => QuizQuestionModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const [],
      latestQuizScorePct: (json['latest_quiz_score_pct'] as num?)?.toInt(),
      mentorTipEn: json['mentor_tip_en'] as String? ?? '',
      mentorTipTe: json['mentor_tip_te'] as String? ?? '',
    );
  }
}
