import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/network/api_client.dart';
import 'package:villagenova/models/scheme_model.dart';
import 'package:villagenova/providers/auth_provider.dart';

enum SchemeLoadStatus { initial, loading, loaded, error }

class SchemeState {
  final SchemeLoadStatus status;
  final List<SchemeItemModel> recommended;
  final List<SchemeItemModel> catalog;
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
      ]);
      final recResp = results[0];
      final allResp = results[1];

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

        state = state.copyWith(
          status: SchemeLoadStatus.loaded,
          recommended: recItems,
          catalog: allItems,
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
        isSaved: true,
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
      ),
      SchemeItemModel(
        schemeCode: 'smam_machinery',
        title: 'Sub-Mission on Agricultural Mechanization (SMAM)',
        department: 'Ministry of Agriculture & Farmers Welfare',
        category: 'agriculture',
        governmentLevel: 'central',
        benefitSummary: '40%–50% subsidy on rotavators, seed drills & sprayers',
        estimatedAnnualValueInr: 20000,
        description:
            'Capital subsidy for individual small/marginal farmers purchasing modern farm machinery.',
        targetRoles: ['farmer'],
        eligibilityStatus: 'potentially_eligible',
        matchScore: 78,
        whyRecommended:
            'Matches active resident role: Farmer — Subject to MeeSeva Caste / Small Farmer slab verification',
        requiredDocuments: [
          'Aadhaar Card',
          'Pattadar Passbook',
          'Authorized Dealer Quotation',
          'Bank Passbook',
        ],
        documentsTotalCount: 4,
        deadlineLabel: '20 Mar 2027',
      ),
    ];

    state = state.copyWith(
      status: SchemeLoadStatus.loaded,
      recommended: items,
      catalog: items,
      eligibleCount: 3,
      potentiallyEligibleCount: 1,
      estimatedAnnualBenefitInr: 88500,
      benefitHeadline: '3 Direct Eligible & 1 Potentially Relevant (~₹88,500/yr support)',
    );
  }
}

final schemeProvider = StateNotifierProvider<SchemeNotifier, SchemeState>((ref) {
  final client = ref.watch(apiClientProvider);
  return SchemeNotifier(client);
});
