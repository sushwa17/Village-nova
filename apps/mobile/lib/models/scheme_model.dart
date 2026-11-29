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
  final bool isSaved;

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
    this.isSaved = false,
  });

  SchemeItemModel copyWith({
    bool? isSaved,
    List<String>? checkedDocuments,
    int? documentsReadyCount,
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
      isSaved: isSaved ?? this.isSaved,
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
      isSaved: json['is_saved'] as bool? ?? false,
    );
  }
}
