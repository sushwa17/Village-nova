import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/network/api_client.dart';
import 'package:villagenova/models/education_model.dart';
import 'package:villagenova/providers/auth_provider.dart';

enum EducationLoadStatus { initial, loading, loaded, error }

class EducationState {
  final EducationLoadStatus status;
  final EducationDashboardModel? dashboard;
  final QuizSubmitResultModel? lastQuizResult;
  final String? lastVoiceReminder;

  const EducationState({
    this.status = EducationLoadStatus.initial,
    this.dashboard,
    this.lastQuizResult,
    this.lastVoiceReminder,
  });

  EducationState copyWith({
    EducationLoadStatus? status,
    EducationDashboardModel? dashboard,
    QuizSubmitResultModel? lastQuizResult,
    String? lastVoiceReminder,
  }) {
    return EducationState(
      status: status ?? this.status,
      dashboard: dashboard ?? this.dashboard,
      lastQuizResult: lastQuizResult ?? this.lastQuizResult,
      lastVoiceReminder: lastVoiceReminder ?? this.lastVoiceReminder,
    );
  }
}

class EducationNotifier extends StateNotifier<EducationState> {
  final ApiClient apiClient;

  EducationNotifier(this.apiClient) : super(const EducationState()) {
    fetchEducationDashboard();
  }

  Future<void> fetchEducationDashboard() async {
    if (state.dashboard == null) {
      state = state.copyWith(status: EducationLoadStatus.loading);
    }
    try {
      final resp = await apiClient.dio.get('/education');
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final dash = EducationDashboardModel.fromJson(
          Map<String, dynamic>.from(resp.data['data'] as Map),
        );
        state = state.copyWith(
          status: EducationLoadStatus.loaded,
          dashboard: dash,
        );
        return;
      }
    } catch (_) {
      // Offline fallback below
    }
    if (state.dashboard == null) {
      _setOfflineFallback();
    }
  }

  Future<bool> updateProfile({
    required String gradeLevel,
    required String targetGoal,
    required int familyIncomeInr,
    required bool isGirlStudent,
  }) async {
    try {
      final resp = await apiClient.dio.put(
        '/education/profile',
        data: {
          'grade_level': gradeLevel,
          'target_goal': targetGoal,
          'family_income_inr': familyIncomeInr,
          'is_girl_student': isGirlStudent,
        },
      );
      if (resp.statusCode == 200) {
        await fetchEducationDashboard();
        return true;
      }
    } catch (_) {
      // ignore offline
    }
    return false;
  }

  Future<bool> toggleBookmark(String scholarshipCode) async {
    try {
      final resp = await apiClient.dio.post(
        '/education/scholarships/$scholarshipCode/bookmark',
      );
      if (resp.statusCode == 200) {
        await fetchEducationDashboard();
        return true;
      }
    } catch (_) {
      // ignore offline
    }
    return false;
  }

  Future<String?> scheduleScholarshipVoiceReminder({
    required String scholarshipCode,
    String language = 'te',
  }) async {
    try {
      final resp = await apiClient.dio.post(
        '/education/scholarships/$scholarshipCode/remind',
        data: {
          'days_before_deadline': 7,
          'language': language,
          'channel': 'push_and_voice',
        },
      );
      if (resp.statusCode == 201 || resp.statusCode == 200) {
        final data = resp.data['data'] as Map<String, dynamic>?;
        final script = data?['voice_script'] as String?;
        state = state.copyWith(lastVoiceReminder: script);
        await fetchEducationDashboard();
        return script;
      }
    } catch (_) {
      // ignore offline
    }
    return null;
  }

  Future<bool> toggleMilestone(String milestoneId) async {
    try {
      final resp = await apiClient.dio.post(
        '/education/milestones/$milestoneId/toggle',
      );
      if (resp.statusCode == 200) {
        await fetchEducationDashboard();
        return true;
      }
    } catch (_) {
      // ignore offline
    }
    return false;
  }

  Future<QuizSubmitResultModel?> submitQuiz(Map<String, int> answers) async {
    try {
      final resp = await apiClient.dio.post(
        '/education/quiz/submit',
        data: {'answers': answers},
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final result = QuizSubmitResultModel.fromJson(
          Map<String, dynamic>.from(resp.data['data'] as Map),
        );
        state = state.copyWith(lastQuizResult: result);
        await fetchEducationDashboard();
        return result;
      }
    } catch (_) {
      // ignore offline
    }
    return null;
  }

  void _setOfflineFallback() {
    const fallback = EducationDashboardModel(
      profile: EducationProfileModel(
        residentId: 'offline_demo',
        learnerName: 'Ravi (Youth / Student)',
        gradeLevel: 'inter_12',
        gradeLabel: 'Inter / Class 12',
        targetGoal: 'PJTSAU Agri-Polytechnic & Government Scholarships',
        familyIncomeInr: 150000,
        isGirlStudent: false,
        preferredLanguage: 'te',
        studyStreakDays: 3,
        totalXp: 120,
      ),
      matchedScholarships: [
        ScholarshipItemModel(
          code: 'ts_epass_postmatric',
          title: 'Telangana ePASS Post-Matric Scholarship (RTF & MTF)',
          titleTe: 'తెలంగాణ ePASS పోస్ట్-మెట్రిక్ స్కాలర్‌షిప్',
          provider: 'Telangana Welfare Departments',
          category: 'state_epass',
          benefitLabel: 'Full Tuition Fee + ₹5,500–₹20,000/yr',
          benefitInr: 25000,
          deadlineLabel: '31 Dec 2026',
          daysLeft: 29,
          eligibilityMatchScore: 95,
          isEligible: true,
          matchReasons: ['Matches Inter / Class 12', 'Income <= ₹2,00,000/yr'],
          requiredDocuments: ['SSC Marks Memo', 'Income Certificate', 'Bonafide'],
          officialUrl: 'https://telanganaepass.cgg.gov.in',
          isBookmarked: true,
          reminderScheduled: false,
        ),
        ScholarshipItemModel(
          code: 'icar_agri_diploma',
          title: 'PJTSAU / ICAR Rural Agriculture Polytechnic Stipend',
          titleTe: 'PJTSAU వ్యవసాయ పాలిటెక్నిక్ స్టైపెండ్',
          provider: 'PJTSAU Telangana & ICAR',
          category: 'agri_diploma',
          benefitLabel: '₹12,000/yr + Rural Hostel Seat',
          benefitInr: 12000,
          deadlineLabel: '15 Jan 2027',
          daysLeft: 44,
          eligibilityMatchScore: 95,
          isEligible: true,
          matchReasons: ['40% Farmer Quota', 'Matches Inter / Class 12'],
          requiredDocuments: ['10th Memo', 'POLYCET Rank Card', 'Pattadar Passbook'],
          officialUrl: 'https://pjtsau.edu.in',
          isBookmarked: true,
          reminderScheduled: false,
        ),
      ],
      eligibleScholarshipsCount: 6,
      bookmarkedCount: 2,
      careerTracks: [
        CareerTrackItemModel(
          code: 'pjtsau_agri_polytechnic',
          title: 'PJTSAU 2-Year Agricultural Polytechnic Diploma',
          titleTe: 'PJTSAU 2 ఏళ్ల వ్యవసాయ పాలిటెక్నిక్ డిప్లొమా',
          category: 'agri_polytechnic',
          durationLabel: '2 Years (4 Semesters)',
          feeOrStipend: '40% Farmer Quota • ePASS Eligible',
          provider: 'PJTSAU Telangana',
          nextIntakeLabel: 'TS POLYCET • May 2027',
          highlights: [
            'Direct eligibility for Village AEO posts',
            '40% seats reserved for farming families',
          ],
          officialUrl: 'https://pjtsau.edu.in',
        ),
      ],
      studyMilestones: [
        LearningMilestoneModel(
          id: 'ms_otr_aadhaar',
          trackCode: 'scholarships',
          title: 'Complete NSP OTR & link Aadhaar with Bank Passbook',
          titleTe: 'NSP OTR పూర్తి చేసి బ్యాంక్ ఖాతాకు ఆధార్ లింక్ చేయండి',
          category: 'scholarship_prep',
          estimatedMinutes: 15,
          xpReward: 30,
          completed: true,
        ),
      ],
      completedMilestonesCount: 1,
      totalMilestonesCount: 4,
      milestoneProgressPct: 25,
      dailyQuiz: [],
      mentorTipEn:
          'Keep your MeeSeva Income Certificate and Aadhaar-linked bank passbook ready before December scholarship deadlines.',
      mentorTipTe:
          'డిసెంబర్ స్కాలర్‌షిప్ గడువు లోపు మీసేవ ఆదాయ పత్రం మరియు ఆధార్ లింక్ సిద్ధం చేసుకోండి.',
    );

    state = state.copyWith(
      status: EducationLoadStatus.loaded,
      dashboard: fallback,
    );
  }
}

final educationProvider =
    StateNotifierProvider<EducationNotifier, EducationState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return EducationNotifier(apiClient);
});
