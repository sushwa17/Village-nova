import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/network/api_client.dart';
import 'package:villagenova/models/scheme_model.dart';
import 'package:villagenova/providers/auth_provider.dart';

enum SchemeLoadStatus { initial, loading, loaded, error }

class SchemeState {
  final SchemeLoadStatus status;
  final List<SchemeItemModel> recommended;
  final List<SchemeItemModel> catalog;
  final List<SchemeApplicationModel> trackedApplications;
  final List<SchemeReminderModel> reminders;
  final List<AppNotificationModel> notifications;
  final int unreadNotificationsCount;
  final String? lastVoiceDigest;
  final bool isGeneratingAlerts;
  final String selectedCategory;
  final String searchQuery;
  final int eligibleCount;
  final int potentiallyEligibleCount;
  final int estimatedAnnualBenefitInr;
  final String benefitHeadline;

  const SchemeState({
    this.status = SchemeLoadStatus.initial,
    this.recommended = const [],
    this.catalog = const [],
    this.trackedApplications = const [],
    this.reminders = const [],
    this.notifications = const [],
    this.unreadNotificationsCount = 0,
    this.lastVoiceDigest,
    this.isGeneratingAlerts = false,
    this.selectedCategory = 'all',
    this.searchQuery = '',
    this.eligibleCount = 0,
    this.potentiallyEligibleCount = 0,
    this.estimatedAnnualBenefitInr = 0,
    this.benefitHeadline = '',
  });

  List<SchemeItemModel> get savedSchemes =>
      catalog.where((s) => s.isSaved).toList();

  List<SchemeItemModel> get filteredExplore {
    return catalog.where((s) {
      final catOk = selectedCategory == 'all' ||
          s.category.toLowerCase() == selectedCategory.toLowerCase();
      if (!catOk) return false;
      if (searchQuery.trim().isEmpty) return true;
      final q = searchQuery.trim().toLowerCase();
      return s.title.toLowerCase().contains(q) ||
          s.description.toLowerCase().contains(q) ||
          s.department.toLowerCase().contains(q) ||
          s.category.toLowerCase().contains(q);
    }).toList();
  }

  SchemeState copyWith({
    SchemeLoadStatus? status,
    List<SchemeItemModel>? recommended,
    List<SchemeItemModel>? catalog,
    List<SchemeApplicationModel>? trackedApplications,
    List<SchemeReminderModel>? reminders,
    List<AppNotificationModel>? notifications,
    int? unreadNotificationsCount,
    String? lastVoiceDigest,
    bool? isGeneratingAlerts,
    String? selectedCategory,
    String? searchQuery,
    int? eligibleCount,
    int? potentiallyEligibleCount,
    int? estimatedAnnualBenefitInr,
    String? benefitHeadline,
  }) {
    return SchemeState(
      status: status ?? this.status,
      recommended: recommended ?? this.recommended,
      catalog: catalog ?? this.catalog,
      trackedApplications: trackedApplications ?? this.trackedApplications,
      reminders: reminders ?? this.reminders,
      notifications: notifications ?? this.notifications,
      unreadNotificationsCount:
          unreadNotificationsCount ?? this.unreadNotificationsCount,
      lastVoiceDigest: lastVoiceDigest ?? this.lastVoiceDigest,
      isGeneratingAlerts: isGeneratingAlerts ?? this.isGeneratingAlerts,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      eligibleCount: eligibleCount ?? this.eligibleCount,
      potentiallyEligibleCount:
          potentiallyEligibleCount ?? this.potentiallyEligibleCount,
      estimatedAnnualBenefitInr:
          estimatedAnnualBenefitInr ?? this.estimatedAnnualBenefitInr,
      benefitHeadline: benefitHeadline ?? this.benefitHeadline,
    );
  }
}

class SchemeNotifier extends StateNotifier<SchemeState> {
  final ApiClient apiClient;

  SchemeNotifier(this.apiClient) : super(const SchemeState()) {
    fetchSchemesData();
  }

  void setCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<void> fetchSchemesData() async {
    if (state.catalog.isEmpty) {
      state = state.copyWith(status: SchemeLoadStatus.loading);
    }
    try {
      final results = await Future.wait([
        apiClient.dio.get('/schemes/recommended'),
        apiClient.dio.get('/schemes'),
        apiClient.dio.get('/schemes/tracked'),
        apiClient.dio.get('/notifications'),
      ]);
      final recResp = results[0];
      final allResp = results[1];
      final trackedResp = results[2];
      final notifResp = results[3];

      if (recResp.statusCode == 200 &&
          recResp.data['data'] != null &&
          allResp.statusCode == 200 &&
          allResp.data['data'] != null) {
        final recJson = Map<String, dynamic>.from(recResp.data['data'] as Map);
        final recItems = (recJson['recommended'] as List<dynamic>? ?? [])
            .map((e) => SchemeItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final allItems = (allResp.data['data'] as List<dynamic>)
            .map((e) => SchemeItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        List<SchemeApplicationModel> trackedItems = state.trackedApplications;
        if (trackedResp.statusCode == 200 && trackedResp.data['data'] != null) {
          trackedItems = (trackedResp.data['data'] as List<dynamic>)
              .map((e) => SchemeApplicationModel.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }

        List<AppNotificationModel> notifItems = state.notifications;
        List<SchemeReminderModel> reminderItems = state.reminders;
        int unreadCount = state.unreadNotificationsCount;
        if (notifResp.statusCode == 200 && notifResp.data['data'] != null) {
          final inbox = Map<String, dynamic>.from(notifResp.data['data'] as Map);
          unreadCount = inbox['unread_count'] as int? ?? 0;
          notifItems = (inbox['notifications'] as List<dynamic>? ?? [])
              .map((e) => AppNotificationModel.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
          reminderItems = (inbox['reminders'] as List<dynamic>? ?? [])
              .map((e) => SchemeReminderModel.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }

        state = state.copyWith(
          status: SchemeLoadStatus.loaded,
          recommended: recItems,
          catalog: allItems,
          trackedApplications: trackedItems,
          reminders: reminderItems,
          notifications: notifItems,
          unreadNotificationsCount: unreadCount,
          eligibleCount: recJson['eligible_count'] as int? ?? recItems.length,
          potentiallyEligibleCount:
              recJson['potentially_eligible_count'] as int? ?? 0,
          estimatedAnnualBenefitInr:
              recJson['estimated_annual_benefit_inr'] as int? ?? 0,
          benefitHeadline: recJson['benefit_headline'] as String? ?? '',
        );
        return;
      }
    } catch (_) {
      // Resilient offline fallback catalog below
    }

    if (state.catalog.isEmpty) {
      _setOfflineFallback();
    }
  }

  Future<bool> toggleSave(String schemeCode) async {
    SchemeItemModel? current;
    for (final s in state.catalog) {
      if (s.schemeCode == schemeCode) {
        current = s;
        break;
      }
    }
    final nextSaved = !(current?.isSaved ?? false);

    List<SchemeItemModel> updateList(List<SchemeItemModel> items) {
      return items
          .map((s) => s.schemeCode == schemeCode ? s.copyWith(isSaved: nextSaved) : s)
          .toList();
    }

    state = state.copyWith(
      recommended: updateList(state.recommended),
      catalog: updateList(state.catalog),
    );

    try {
      await apiClient.dio.post('/schemes/$schemeCode/save');
    } catch (_) {
      // Keep optimistic saved state offline
    }
    return nextSaved;
  }

  Future<void> toggleDocumentChecked({
    required String schemeCode,
    required String documentName,
    required bool checked,
  }) async {
    List<SchemeItemModel> updateDocs(List<SchemeItemModel> items) {
      return items.map((s) {
        if (s.schemeCode != schemeCode) return s;
        final nextSet = Set<String>.from(s.checkedDocuments);
        if (checked) {
          nextSet.add(documentName);
        } else {
          nextSet.remove(documentName);
        }
        return s.copyWith(checkedDocuments: nextSet.toList());
      }).toList();
    }

    state = state.copyWith(
      recommended: updateDocs(state.recommended),
      catalog: updateDocs(state.catalog),
    );

    try {
      await apiClient.dio.patch(
        '/schemes/$schemeCode/checklist',
        data: {
          'document_name': documentName,
          'checked': checked,
        },
      );
    } catch (_) {
      // Retain optimistic checklist state offline
    }
  }

  Future<SchemeApplicationModel?> trackSchemeApplication({
    required String schemeCode,
    required String status,
    String? referenceNumber,
    String? submissionChannel,
    String? notes,
  }) async {
    try {
      final resp = await apiClient.dio.post(
        '/schemes/$schemeCode/track',
        data: {
          'status': status,
          if (referenceNumber != null && referenceNumber.trim().isNotEmpty)
            'reference_number': referenceNumber.trim(),
          if (submissionChannel != null && submissionChannel.trim().isNotEmpty)
            'submission_channel': submissionChannel.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final tracked = SchemeApplicationModel.fromJson(
          Map<String, dynamic>.from(resp.data['data'] as Map),
        );
        await fetchSchemesData();
        return tracked;
      }
    } catch (_) {
      // Offline optimistic tracking fallback
      final scheme = state.catalog.firstWhere(
        (s) => s.schemeCode == schemeCode,
        orElse: () => state.recommended.first,
      );
      final localApp = SchemeApplicationModel(
        id: 'local_$schemeCode',
        schemeCode: schemeCode,
        schemeTitle: scheme.title,
        department: scheme.department,
        benefitSummary: scheme.benefitSummary,
        status: status,
        statusLabel: _labelForStatus(status),
        progressPercent: _percentForStatus(status),
        referenceNumber: referenceNumber,
        submissionChannel: submissionChannel ?? scheme.applicationMode,
        notes: notes,
        nextStepLabel: 'Synced locally; will push to server when connected.',
        deadlineLabel: scheme.deadlineLabel,
        documentsReadyCount: scheme.documentsReadyCount,
        documentsTotalCount: scheme.documentsTotalCount,
        requiredDocuments: scheme.requiredDocuments,
        checkedDocuments: scheme.checkedDocuments,
        timelineSteps: _stepsForStatus(status),
        hasActiveReminder: scheme.hasActiveReminder,
        updatedAt: DateTime.now().toIso8601String(),
      );
      final others = state.trackedApplications
          .where((a) => a.schemeCode != schemeCode)
          .toList();
      state = state.copyWith(
        trackedApplications: [localApp, ...others],
        recommended: state.recommended
            .map((s) => s.schemeCode == schemeCode
                ? s.copyWith(trackingStatus: status, trackingReference: referenceNumber, isSaved: true)
                : s)
            .toList(),
        catalog: state.catalog
            .map((s) => s.schemeCode == schemeCode
                ? s.copyWith(trackingStatus: status, trackingReference: referenceNumber, isSaved: true)
                : s)
            .toList(),
      );
      return localApp;
    }
    return null;
  }

  Future<SchemeReminderModel?> setSchemeReminder({
    required String schemeCode,
    int daysBeforeDeadline = 7,
    String channel = 'push_and_voice',
    String language = 'te',
    String? customNote,
  }) async {
    try {
      final resp = await apiClient.dio.post(
        '/schemes/$schemeCode/reminders',
        data: {
          'days_before_deadline': daysBeforeDeadline,
          'channel': channel,
          'language': language,
          if (customNote != null && customNote.trim().isNotEmpty)
            'custom_note': customNote.trim(),
        },
      );
      if ((resp.statusCode == 200 || resp.statusCode == 201) &&
          resp.data['data'] != null) {
        final created = SchemeReminderModel.fromJson(
          Map<String, dynamic>.from(resp.data['data'] as Map),
        );
        await fetchSchemesData();
        return created;
      }
    } catch (_) {
      final scheme = state.catalog.firstWhere(
        (s) => s.schemeCode == schemeCode,
        orElse: () => state.recommended.first,
      );
      final fallbackRem = SchemeReminderModel(
        id: 'local_rem_$schemeCode',
        schemeCode: schemeCode,
        schemeTitle: scheme.title,
        remindAt: DateTime.now().add(Duration(days: daysBeforeDeadline)).toIso8601String(),
        daysBeforeDeadline: daysBeforeDeadline,
        channel: channel,
        language: language,
        voiceScript: language == 'te'
            ? 'నమస్కారం! ${scheme.title} పథకం దరఖాస్తు రిమైండర్: ఆధార్ మరియు పాస్‌బుక్ సిద్ధంగా ఉంచుకోండి.'
            : 'Reminder for ${scheme.title}: keep Aadhaar and Passbook ready ahead of the deadline.',
        voiceScriptEnglish:
            'Reminder for ${scheme.title}: keep Aadhaar and Passbook ready ahead of the deadline.',
        notificationTitle: '⏰ Reminder Set: ${scheme.title}',
        notificationBody: 'Scheduled $daysBeforeDeadline days before deadline.',
      );
      final others = state.reminders.where((r) => r.schemeCode != schemeCode).toList();
      state = state.copyWith(
        reminders: [fallbackRem, ...others],
        recommended: state.recommended
            .map((s) => s.schemeCode == schemeCode ? s.copyWith(hasActiveReminder: true) : s)
            .toList(),
        catalog: state.catalog
            .map((s) => s.schemeCode == schemeCode ? s.copyWith(hasActiveReminder: true) : s)
            .toList(),
      );
      return fallbackRem;
    }
    return null;
  }

  Future<void> cancelReminder(String reminderId) async {
    state = state.copyWith(
      reminders: state.reminders.where((r) => r.id != reminderId).toList(),
    );
    try {
      await apiClient.dio.delete('/schemes/reminders/$reminderId');
      await fetchSchemesData();
    } catch (_) {
      // Retain local removal offline
    }
  }

  Future<String?> generateDeadlineAlerts({String language = 'te'}) async {
    state = state.copyWith(isGeneratingAlerts: true);
    try {
      final resp = await apiClient.dio.post(
        '/notifications/generate-deadline-alerts',
        data: {'language': language, 'within_days': 120},
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final data = Map<String, dynamic>.from(resp.data['data'] as Map);
        final digest = data['voice_digest'] as String? ?? '';
        state = state.copyWith(
          isGeneratingAlerts: false,
          lastVoiceDigest: digest,
        );
        await fetchSchemesData();
        return digest;
      }
    } catch (_) {
      // Offline fallback voice digest
    }
    state = state.copyWith(isGeneratingAlerts: false);
    return state.lastVoiceDigest;
  }

  Future<void> markNotificationRead(String notificationId) async {
    final updated = state.notifications
        .map((n) => n.id == notificationId ? n.copyWith(isRead: true) : n)
        .toList();
    state = state.copyWith(
      notifications: updated,
      unreadNotificationsCount: updated.where((n) => !n.isRead).length,
    );
    try {
      await apiClient.dio.patch('/notifications/$notificationId/read');
    } catch (_) {}
  }

  Future<void> markAllNotificationsRead() async {
    final updated = state.notifications.map((n) => n.copyWith(isRead: true)).toList();
    state = state.copyWith(
      notifications: updated,
      unreadNotificationsCount: 0,
    );
    try {
      await apiClient.dio.post('/notifications/read-all');
    } catch (_) {}
  }

  String _labelForStatus(String status) {
    switch (status) {
      case 'submitted':
        return 'Submitted';
      case 'under_verification':
        return 'Under Verification';
      case 'approved':
        return 'Approved';
      case 'disbursed':
        return 'Benefit Credited';
      default:
        return 'Preparing Docs';
    }
  }

  int _percentForStatus(String status) {
    switch (status) {
      case 'submitted':
        return 50;
      case 'under_verification':
        return 75;
      case 'approved':
        return 90;
      case 'disbursed':
        return 100;
      default:
        return 25;
    }
  }

  List<SchemeTimelineStepModel> _stepsForStatus(String status) {
    const order = [
      ('preparing_docs', 'Preparing Docs'),
      ('submitted', 'Submitted'),
      ('under_verification', 'Under Verification'),
      ('approved', 'Approved'),
      ('disbursed', 'Benefit Credited'),
    ];
    final currentIdx = order.indexWhere((e) => e.$1 == status);
    final idx = currentIdx < 0 ? 0 : currentIdx;
    return [
      for (int i = 0; i < order.length; i++)
        SchemeTimelineStepModel(
          stepKey: order[i].$1,
          label: order[i].$2,
          completed: i <= idx,
          isCurrent: i == idx,
        ),
    ];
  }

  void _setOfflineFallback() {
    const items = [
      SchemeItemModel(
        schemeCode: 'pm_kisan',
        title: 'PM-KISAN Samman Nidhi (17th Installment)',
        department: 'Ministry of Agriculture & Farmers Welfare',
        category: 'agriculture',
        governmentLevel: 'central',
        benefitSummary: '₹6,000 / year Direct Benefit Transfer (₹2,000 every 4 months)',
        estimatedAnnualValueInr: 6000,
        description:
            'Direct income support of ₹6,000 per year into Aadhaar-seeded bank accounts of small and marginal landholding farmers.',
        targetRoles: ['farmer'],
        eligibilityStatus: 'eligible',
        matchScore: 97,
        whyRecommended:
            'Matches active resident role: Farmer • Landholding 2.5 acres is within <= 5.0 acre ceiling',
        requiredDocuments: [
          'Aadhaar Card (e-KYC Completed)',
          'Pattadar Passbook / RoR Land Record',
          'Aadhaar-Seeded Bank Passbook',
        ],
        checkedDocuments: ['Aadhaar Card (e-KYC Completed)'],
        documentsReadyCount: 1,
        documentsTotalCount: 3,
        deadlineLabel: '31 Mar 2027',
        daysUntilDeadline: 122,
        isSaved: true,
        trackingStatus: 'submitted',
        trackingReference: 'PMK-TS-VKB-2026-8841',
      ),
      SchemeItemModel(
        schemeCode: 'rythu_bharosa',
        title: 'Telangana Rythu Bharosa Investment Support',
        department: 'Department of Agriculture, Govt. of Telangana',
        category: 'agriculture',
        governmentLevel: 'state',
        state: 'Telangana',
        benefitSummary: '₹37,500 / year (₹15,000/acre across 2.5 acres)',
        estimatedAnnualValueInr: 37500,
        description:
            'Seasonal crop input grant for Telangana cultivators ahead of Kharif and Rabi sowing.',
        targetRoles: ['farmer'],
        eligibilityStatus: 'eligible',
        matchScore: 95,
        whyRecommended:
            'Matches active resident role: Farmer • Verified Telangana resident (Ananthagiri)',
        requiredDocuments: [
          'Telangana Pattadar Passbook',
          'Aadhaar Card',
          'DBT Bank Account Details',
        ],
        documentsTotalCount: 3,
        deadlineLabel: '31 Jan 2027',
        daysUntilDeadline: 63,
        hasActiveReminder: true,
      ),
      SchemeItemModel(
        schemeCode: 'ts_micro_irrigation',
        title: 'Telangana Micro Irrigation Project (Drip & Sprinkler)',
        department: 'Telangana State Micro Irrigation Project (TSMIP)',
        category: 'irrigation',
        governmentLevel: 'state',
        state: 'Telangana',
        benefitSummary: '70%–90% capital subsidy on drip & sprinkler irrigation kits',
        estimatedAnnualValueInr: 45000,
        description:
            'Subsidized drip and sprinkler installation conserving borewell groundwater.',
        targetRoles: ['farmer'],
        eligibilityStatus: 'eligible',
        matchScore: 93,
        whyRecommended:
            "Registered 'borewell' irrigation source qualifies • Landholding <= 12.5 acres",
        requiredDocuments: [
          'Pattadar Passbook',
          'Aadhaar Card',
          'Borewell / Electricity Service Connection Copy',
        ],
        documentsTotalCount: 3,
        deadlineLabel: '28 Feb 2027',
        daysUntilDeadline: 91,
      ),
    ];

    final tracked = [
      SchemeApplicationModel(
        id: 'offline_pm_kisan',
        schemeCode: 'pm_kisan',
        schemeTitle: 'PM-KISAN Samman Nidhi (17th Installment)',
        department: 'Ministry of Agriculture & Farmers Welfare',
        benefitSummary: '₹6,000 / year Direct Benefit Transfer (₹2,000 every 4 months)',
        status: 'submitted',
        statusLabel: 'Submitted',
        progressPercent: 50,
        referenceNumber: 'PMK-TS-VKB-2026-8841',
        submissionChannel: 'PM-KISAN Portal / MeeSeva',
        notes: 'e-KYC verified at Ananthagiri CSC; awaiting Mandal AEO sign-off.',
        nextStepLabel: 'Keep your acknowledgement slip safe; Mandal AEO field check usually completes within 7–10 days.',
        deadlineLabel: '31 Mar 2027',
        daysUntilDeadline: 122,
        documentsReadyCount: 1,
        documentsTotalCount: 3,
        requiredDocuments: items[0].requiredDocuments,
        checkedDocuments: items[0].checkedDocuments,
        timelineSteps: _stepsForStatus('submitted'),
        updatedAt: DateTime.now().toIso8601String(),
      ),
    ];

    const reminders = [
      SchemeReminderModel(
        id: 'offline_rem_rythu',
        schemeCode: 'rythu_bharosa',
        schemeTitle: 'Telangana Rythu Bharosa Investment Support',
        remindAt: '2027-01-24T09:00:00Z',
        daysBeforeDeadline: 7,
        channel: 'push_and_voice',
        language: 'te',
        voiceScript:
            'నమస్కారం రవి గారు! Telangana Rythu Bharosa Investment Support పథకం దరఖాస్తు రిమైండర్: గడువు 31 Jan 2027. Telangana Pattadar Passbook, Aadhaar Card సిద్ధంగా ఉంచుకుని సమీప RBK కేంద్రంలో నమోదు పూర్తి చేయండి.',
        voiceScriptEnglish:
            'Namaste Ravi! Reminder for Telangana Rythu Bharosa Investment Support: deadline 31 Jan 2027. Keep Telangana Pattadar Passbook and Aadhaar Card ready.',
        notificationTitle: '⏰ Deadline Alert: Telangana Rythu Bharosa Investment Support',
        notificationBody: 'Due 31 Jan 2027 • Prepare Pattadar Passbook & Aadhaar Card.',
      ),
    ];

    const notifs = [
      AppNotificationModel(
        id: 'offline_notif_1',
        domain: 'scheme',
        title: '⏰ Deadline Alert: Telangana Rythu Bharosa',
        body: 'Due 31 Jan 2027 • Keep Pattadar Passbook & Aadhaar ready for RBK submission.',
        voiceScript:
            'నమస్కారం రవి గారు! రైతు భరోసా దరఖాస్తు గడువు 31 జనవరి 2027. ఆధార్ మరియు పట్టాదార్ పాస్‌బుక్ సిద్ధంగా ఉంచుకోండి.',
        language: 'te',
        priority: 'high',
        relatedCode: 'rythu_bharosa',
        createdAt: '2026-11-29T09:00:00Z',
      ),
      AppNotificationModel(
        id: 'offline_notif_2',
        domain: 'village',
        title: '⚡ Ananthagiri 3-Phase Borewell Power Alert',
        body: 'Grid maintenance schedule active: 4:00 AM–11:00 AM & 7:00 PM–10:00 PM.',
        language: 'te',
        priority: 'critical',
        relatedCode: 'bul_001',
        createdAt: '2026-11-29T07:00:00Z',
      ),
    ];

    state = state.copyWith(
      status: SchemeLoadStatus.loaded,
      recommended: items,
      catalog: items,
      trackedApplications: tracked,
      reminders: reminders,
      notifications: notifs,
      unreadNotificationsCount: notifs.length,
      eligibleCount: 3,
      potentiallyEligibleCount: 0,
      estimatedAnnualBenefitInr: 88500,
      benefitHeadline: '3 Direct Eligible Schemes (~₹88,500/yr support)',
    );
  }
}

final schemeProvider = StateNotifierProvider<SchemeNotifier, SchemeState>((ref) {
  final client = ref.watch(apiClientProvider);
  return SchemeNotifier(client);
});
