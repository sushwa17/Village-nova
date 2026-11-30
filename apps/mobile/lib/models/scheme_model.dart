class SchemeItemModel {
  final String schemeCode;
  final String title;
  final String department;
  final String category;
  final String governmentLevel;
  final String state;
  final String benefitSummary;
  final int estimatedAnnualValueInr;
  final String description;
  final List<String> targetRoles;
  final String eligibilityStatus; // 'eligible', 'potentially_eligible', 'not_eligible'
  final int matchScore;
  final String whyRecommended;
  final List<String> matchReasons;
  final List<String> missingVerifications;
  final List<String> requiredDocuments;
  final List<String> checkedDocuments;
  final int documentsReadyCount;
  final int documentsTotalCount;
  final String applicationMode;
  final String? officialPortalUrl;
  final String? deadlineLabel;
  final int? daysUntilDeadline;
  final bool isSaved;
  final String? trackingStatus;
  final String? trackingReference;
  final bool hasActiveReminder;

  const SchemeItemModel({
    required this.schemeCode,
    required this.title,
    required this.department,
    required this.category,
    required this.governmentLevel,
    this.state = 'All India',
    required this.benefitSummary,
    this.estimatedAnnualValueInr = 0,
    required this.description,
    this.targetRoles = const [],
    required this.eligibilityStatus,
    this.matchScore = 85,
    required this.whyRecommended,
    this.matchReasons = const [],
    this.missingVerifications = const [],
    this.requiredDocuments = const [],
    this.checkedDocuments = const [],
    this.documentsReadyCount = 0,
    this.documentsTotalCount = 0,
    this.applicationMode = 'Online / MeeSeva / RBK',
    this.officialPortalUrl,
    this.deadlineLabel,
    this.daysUntilDeadline,
    this.isSaved = false,
    this.trackingStatus,
    this.trackingReference,
    this.hasActiveReminder = false,
  });

  SchemeItemModel copyWith({
    bool? isSaved,
    List<String>? checkedDocuments,
    int? documentsReadyCount,
    String? trackingStatus,
    String? trackingReference,
    bool? hasActiveReminder,
  }) {
    final nextChecked = checkedDocuments ?? this.checkedDocuments;
    return SchemeItemModel(
      schemeCode: schemeCode,
      title: title,
      department: department,
      category: category,
      governmentLevel: governmentLevel,
      state: state,
      benefitSummary: benefitSummary,
      estimatedAnnualValueInr: estimatedAnnualValueInr,
      description: description,
      targetRoles: targetRoles,
      eligibilityStatus: eligibilityStatus,
      matchScore: matchScore,
      whyRecommended: whyRecommended,
      matchReasons: matchReasons,
      missingVerifications: missingVerifications,
      requiredDocuments: requiredDocuments,
      checkedDocuments: nextChecked,
      documentsReadyCount: documentsReadyCount ?? nextChecked.length,
      documentsTotalCount: requiredDocuments.length,
      applicationMode: applicationMode,
      officialPortalUrl: officialPortalUrl,
      deadlineLabel: deadlineLabel,
      daysUntilDeadline: daysUntilDeadline,
      isSaved: isSaved ?? this.isSaved,
      trackingStatus: trackingStatus ?? this.trackingStatus,
      trackingReference: trackingReference ?? this.trackingReference,
      hasActiveReminder: hasActiveReminder ?? this.hasActiveReminder,
    );
  }

  factory SchemeItemModel.fromJson(Map<String, dynamic> json) {
    final reqDocs = (json['required_documents'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];
    final chkDocs = (json['checked_documents'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];
    return SchemeItemModel(
      schemeCode: json['scheme_code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      department: json['department'] as String? ?? '',
      category: json['category'] as String? ?? 'agriculture',
      governmentLevel: json['government_level'] as String? ?? 'central',
      state: json['state'] as String? ?? 'All India',
      benefitSummary: json['benefit_summary'] as String? ?? '',
      estimatedAnnualValueInr: json['estimated_annual_value_inr'] as int? ?? 0,
      description: json['description'] as String? ?? '',
      targetRoles: (json['target_roles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      eligibilityStatus: json['eligibility_status'] as String? ?? 'eligible',
      matchScore: json['match_score'] as int? ?? 85,
      whyRecommended: json['why_recommended'] as String? ?? '',
      matchReasons: (json['match_reasons'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      missingVerifications: (json['missing_verifications'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      requiredDocuments: reqDocs,
      checkedDocuments: chkDocs,
      documentsReadyCount: json['documents_ready_count'] as int? ?? chkDocs.length,
      documentsTotalCount: json['documents_total_count'] as int? ?? reqDocs.length,
      applicationMode: json['application_mode'] as String? ?? 'Online / MeeSeva',
      officialPortalUrl: json['official_portal_url'] as String?,
      deadlineLabel: json['deadline_label'] as String?,
      daysUntilDeadline: json['days_until_deadline'] as int?,
      isSaved: json['is_saved'] as bool? ?? false,
      trackingStatus: json['tracking_status'] as String?,
      trackingReference: json['tracking_reference'] as String?,
      hasActiveReminder: json['has_active_reminder'] as bool? ?? false,
    );
  }
}

class SchemeTimelineStepModel {
  final String stepKey;
  final String label;
  final bool completed;
  final bool isCurrent;

  const SchemeTimelineStepModel({
    required this.stepKey,
    required this.label,
    required this.completed,
    required this.isCurrent,
  });

  factory SchemeTimelineStepModel.fromJson(Map<String, dynamic> json) {
    return SchemeTimelineStepModel(
      stepKey: json['step_key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      completed: json['completed'] as bool? ?? false,
      isCurrent: json['is_current'] as bool? ?? false,
    );
  }
}

class SchemeApplicationModel {
  final String id;
  final String schemeCode;
  final String schemeTitle;
  final String department;
  final String benefitSummary;
  final String status;
  final String statusLabel;
  final int progressPercent;
  final String? referenceNumber;
  final String submissionChannel;
  final String? notes;
  final String nextStepLabel;
  final String? deadlineLabel;
  final int? daysUntilDeadline;
  final int documentsReadyCount;
  final int documentsTotalCount;
  final List<String> requiredDocuments;
  final List<String> checkedDocuments;
  final List<SchemeTimelineStepModel> timelineSteps;
  final bool hasActiveReminder;
  final String? nextReminderAt;
  final String updatedAt;

  const SchemeApplicationModel({
    required this.id,
    required this.schemeCode,
    required this.schemeTitle,
    required this.department,
    required this.benefitSummary,
    required this.status,
    required this.statusLabel,
    required this.progressPercent,
    this.referenceNumber,
    this.submissionChannel = 'RBK / MeeSeva',
    this.notes,
    required this.nextStepLabel,
    this.deadlineLabel,
    this.daysUntilDeadline,
    this.documentsReadyCount = 0,
    this.documentsTotalCount = 0,
    this.requiredDocuments = const [],
    this.checkedDocuments = const [],
    this.timelineSteps = const [],
    this.hasActiveReminder = false,
    this.nextReminderAt,
    required this.updatedAt,
  });

  factory SchemeApplicationModel.fromJson(Map<String, dynamic> json) {
    return SchemeApplicationModel(
      id: json['id'] as String? ?? '',
      schemeCode: json['scheme_code'] as String? ?? '',
      schemeTitle: json['scheme_title'] as String? ?? '',
      department: json['department'] as String? ?? '',
      benefitSummary: json['benefit_summary'] as String? ?? '',
      status: json['status'] as String? ?? 'preparing_docs',
      statusLabel: json['status_label'] as String? ?? 'Preparing Docs',
      progressPercent: json['progress_percent'] as int? ?? 25,
      referenceNumber: json['reference_number'] as String?,
      submissionChannel: json['submission_channel'] as String? ?? 'RBK / MeeSeva',
      notes: json['notes'] as String?,
      nextStepLabel: json['next_step_label'] as String? ?? '',
      deadlineLabel: json['deadline_label'] as String?,
      daysUntilDeadline: json['days_until_deadline'] as int?,
      documentsReadyCount: json['documents_ready_count'] as int? ?? 0,
      documentsTotalCount: json['documents_total_count'] as int? ?? 0,
      requiredDocuments: (json['required_documents'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      checkedDocuments: (json['checked_documents'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      timelineSteps: (json['timeline_steps'] as List<dynamic>?)
              ?.map((e) => SchemeTimelineStepModel.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      hasActiveReminder: json['has_active_reminder'] as bool? ?? false,
      nextReminderAt: json['next_reminder_at'] as String?,
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }
}

class SchemeReminderModel {
  final String id;
  final String schemeCode;
  final String schemeTitle;
  final String remindAt;
  final int daysBeforeDeadline;
  final String channel;
  final String language;
  final String voiceScript;
  final String voiceScriptEnglish;
  final String notificationTitle;
  final String notificationBody;
  final String status;

  const SchemeReminderModel({
    required this.id,
    required this.schemeCode,
    required this.schemeTitle,
    required this.remindAt,
    required this.daysBeforeDeadline,
    required this.channel,
    required this.language,
    required this.voiceScript,
    required this.voiceScriptEnglish,
    required this.notificationTitle,
    required this.notificationBody,
    this.status = 'scheduled',
  });

  factory SchemeReminderModel.fromJson(Map<String, dynamic> json) {
    return SchemeReminderModel(
      id: json['id'] as String? ?? '',
      schemeCode: json['scheme_code'] as String? ?? '',
      schemeTitle: json['scheme_title'] as String? ?? '',
      remindAt: json['remind_at'] as String? ?? '',
      daysBeforeDeadline: json['days_before_deadline'] as int? ?? 7,
      channel: json['channel'] as String? ?? 'push_and_voice',
      language: json['language'] as String? ?? 'te',
      voiceScript: json['voice_script'] as String? ?? '',
      voiceScriptEnglish: json['voice_script_english'] as String? ?? '',
      notificationTitle: json['notification_title'] as String? ?? '',
      notificationBody: json['notification_body'] as String? ?? '',
      status: json['status'] as String? ?? 'scheduled',
    );
  }
}

class AppNotificationModel {
  final String id;
  final String domain;
  final String title;
  final String body;
  final String? voiceScript;
  final String language;
  final String priority;
  final String? relatedCode;
  final bool isRead;
  final String createdAt;

  const AppNotificationModel({
    required this.id,
    required this.domain,
    required this.title,
    required this.body,
    this.voiceScript,
    this.language = 'en',
    this.priority = 'normal',
    this.relatedCode,
    this.isRead = false,
    required this.createdAt,
  });

  AppNotificationModel copyWith({bool? isRead}) {
    return AppNotificationModel(
      id: id,
      domain: domain,
      title: title,
      body: body,
      voiceScript: voiceScript,
      language: language,
      priority: priority,
      relatedCode: relatedCode,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    return AppNotificationModel(
      id: json['id'] as String? ?? '',
      domain: json['domain'] as String? ?? 'scheme',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      voiceScript: json['voice_script'] as String?,
      language: json['language'] as String? ?? 'en',
      priority: json['priority'] as String? ?? 'normal',
      relatedCode: json['related_code'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}
