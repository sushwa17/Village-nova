import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/models/education_model.dart';
import 'package:villagenova/providers/education_provider.dart';
import 'package:villagenova/providers/scheme_provider.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_chip.dart';

class MyEducationView extends ConsumerStatefulWidget {
  const MyEducationView({super.key});

  @override
  ConsumerState<MyEducationView> createState() => _MyEducationViewState();
}

class _MyEducationViewState extends ConsumerState<MyEducationView> {
  final Map<String, int> _selectedAnswers = {};
  bool _quizInTelugu = false;
  bool _isSubmittingQuiz = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(educationProvider.notifier).fetchEducationDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final eduState = ref.watch(educationProvider);
    final dash = eduState.dashboard;

    if (eduState.status == EducationLoadStatus.loading && dash == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryGreen),
      );
    }

    if (dash == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'Unable to load Education & Scholarships Hub.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () =>
          ref.read(educationProvider.notifier).fetchEducationDashboard(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
        children: [
          // 1. Animated Lakshmi & Raju Education Companion Banner
          const StoryCompanionBanner(
            screenId: StoryGuideScreenId.myEducation,
          ),
          const SizedBox(height: 14),

          // 2. 3D Learner Profile, Study Streak & XP Card
          _buildLearnerHeroCard(dash),
          const SizedBox(height: 16),

          // 3. Matched Government Scholarships Section
          _buildSectionHeader(
            'MATCHED SCHOLARSHIPS • స్కాలర్‌షిప్‌లు',
            '${dash.eligibleScholarshipsCount} Eligible',
            AppColors.primaryGreen,
          ),
          const SizedBox(height: 8),
          ...dash.matchedScholarships.take(5).map(_buildScholarshipCard),
          const SizedBox(height: 16),

          // 4. Interactive Daily 3-Question Bilingual Practice Quiz
          if (dash.dailyQuiz.isNotEmpty) ...[
            _buildSectionHeader(
              'DAILY BILINGUAL QUIZ • రోజువారీ క్విజ్',
              dash.latestQuizScorePct != null
                  ? 'Best: ${dash.latestQuizScorePct}%'
                  : '+60 XP',
              AppColors.terracotta,
            ),
            const SizedBox(height: 8),
            _buildDailyQuizCard(dash, eduState.lastQuizResult),
            const SizedBox(height: 16),
          ],

          // 5. Study & Scholarship Readiness Milestones
          _buildSectionHeader(
            'STUDY MILESTONES • లక్ష్యాలు',
            '${dash.completedMilestonesCount}/${dash.totalMilestonesCount} Done',
            AppColors.secondaryGold,
          ),
          const SizedBox(height: 8),
          _buildMilestonesCard(dash),
          const SizedBox(height: 16),

          // 6. Rural Youth Career & Skill Tracks
          _buildSectionHeader(
            'RURAL CAREER TRACKS • ఉపాధి కోర్సులు',
            '${dash.careerTracks.length} Pathways',
            AppColors.infoBlue,
          ),
          const SizedBox(height: 8),
          ...dash.careerTracks.map(_buildCareerTrackCard),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String badgeText, Color badgeColor) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: AppColors.textMuted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: badgeColor.withOpacity(0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: badgeColor.withOpacity(0.4)),
          ),
          child: Text(
            badgeText,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: badgeColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLearnerHeroCard(EducationDashboardModel dash) {
    final p = dash.profile;
    final progressVal = dash.totalMilestonesCount > 0
        ? (dash.completedMilestonesCount / dash.totalMilestonesCount)
            .clamp(0.0, 1.0)
        : 0.0;

    return Depth3DCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEEF7F2), Color(0xFFDCEEE4)],
      ),
      borderColor: const Color(0xFFA2D2B6),
      lipColor: const Color(0xFF79B492),
      lipDepth: 4.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Tactile3DIconTile(
                icon: Icons.school_rounded,
                size: 46,
                iconSize: 24,
                gradientColors: [Color(0xFF288250), Color(0xFF155331)],
                lipColor: Color(0xFF0D3820),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.gradeLabel,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.targetGoal,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => _showEditProfileModal(p),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryGreen),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 14,
                        color: AppColors.primaryGreenDark,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryGreenDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 3 Metric Pills: Study Streak, Total XP, Bookmarked Scholarships
          Row(
            children: [
              Expanded(
                child: _buildStatChip(
                  '🔥 ${p.studyStreakDays}d Streak',
                  const Color(0xFFFFF4E5),
                  AppColors.terracottaDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatChip(
                  '⭐ ${p.totalXp} XP',
                  const Color(0xFFFFFBEB),
                  const Color(0xFF92400E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatChip(
                  '🔖 ${dash.bookmarkedCount} Saved',
                  const Color(0xFFEFF6FF),
                  AppColors.infoBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Scholarship & Exam Readiness',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryGreenDark,
                ),
              ),
              Text(
                '${dash.milestoneProgressPct}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryGreenDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressVal,
              minHeight: 8,
              backgroundColor: const Color(0xFFC8E4D3),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primaryGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildScholarshipCard(ScholarshipItemModel s) {
    final statusColor = s.isEligible
        ? AppColors.primaryGreen
        : AppColors.textMuted;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Depth3DCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 18,
        borderColor: s.isEligible
            ? const Color(0xFFB3DFC2)
            : AppColors.warmBorder,
        lipColor: s.isEligible
            ? const Color(0xFF8CCAA2)
            : AppColors.warmLip,
        lipDepth: 3.5,
        enableHoverTilt: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              s.isEligible
                                  ? 'Eligible • ${s.eligibilityMatchScore}%'
                                  : 'Other Stage',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: statusColor,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF4E5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Closes: ${s.deadlineLabel}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.terracottaDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        s.title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.titleTe,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryGreenDark,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: s.isBookmarked ? 'Saved' : 'Save Scholarship',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await ref
                        .read(educationProvider.notifier)
                        .toggleBookmark(s.code);
                  },
                  icon: Icon(
                    s.isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: s.isBookmarked
                        ? AppColors.terracotta
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE9CA79)),
              ),
              child: Text(
                '💰 ${s.benefitLabel}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF78350F),
                ),
              ),
            ),
            if (s.requiredDocuments.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Docs: ${s.requiredDocuments.take(3).join(' • ')}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.provider,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _handleScheduleVoiceReminder(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: s.reminderScheduled
                          ? const Color(0xFFE9F6EE)
                          : const Color(0xFFFDF0E9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: s.reminderScheduled
                            ? AppColors.primaryGreen
                            : AppColors.terracotta,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          s.reminderScheduled
                              ? Icons.notifications_active_rounded
                              : Icons.volume_up_rounded,
                          size: 14,
                          color: s.reminderScheduled
                              ? AppColors.primaryGreenDark
                              : AppColors.terracottaDark,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          s.reminderScheduled ? 'Alert Set ✓' : 'Voice Alert',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: s.reminderScheduled
                                ? AppColors.primaryGreenDark
                                : AppColors.terracottaDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleScheduleVoiceReminder(ScholarshipItemModel s) async {
    final messenger = ScaffoldMessenger.of(context);
    final script = await ref
        .read(educationProvider.notifier)
        .scheduleScholarshipVoiceReminder(
          scholarshipCode: s.code,
          language: 'te',
        );
    // Refresh notifications count in schemeProvider as well
    ref.read(schemeProvider.notifier).fetchSchemesData();
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          script != null
              ? '🔊 Telugu voice reminder added to Notifications!'
              : 'Reminder queued for ${s.title}',
        ),
      ),
    );
  }

  Widget _buildDailyQuizCard(
    EducationDashboardModel dash,
    QuizSubmitResultModel? result,
  ) {
    return Depth3DCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF8F2), Color(0xFFFCEEE2)],
      ),
      borderColor: const Color(0xFFE7B69B),
      lipColor: const Color(0xFFC98A68),
      lipDepth: 4,
      enableHoverTilt: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Tactile3DIconTile(
                icon: Icons.quiz_rounded,
                size: 40,
                iconSize: 20,
                gradientColors: [Color(0xFFE06E3F), Color(0xFFB5441E)],
                lipColor: Color(0xFF7D290D),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '3-Minute Practice Quiz',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Agri-Science • Scholarships • Rural Aptitude',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _quizInTelugu = !_quizInTelugu),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _quizInTelugu ? 'EN' : 'తెలుగు',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...dash.dailyQuiz.asMap().entries.map((entry) {
            final idx = entry.key;
            final q = entry.value;
            final chosen = _selectedAnswers[q.id];
            final fbMatches = result?.feedback.where((f) => f.questionId == q.id);
            final fb = (fbMatches != null && fbMatches.isNotEmpty)
                ? fbMatches.first
                : null;
            final opts = _quizInTelugu ? q.optionsTe : q.optionsEn;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.warmBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Q${idx + 1}. ${q.subject}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.terracotta,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _quizInTelugu ? q.questionTe : q.questionEn,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...opts.asMap().entries.map((optEntry) {
                    final oIdx = optEntry.key;
                    final oText = optEntry.value;
                    final isSelected = chosen == oIdx;
                    Color tileBg = const Color(0xFFFAF6EE);
                    Color tileBorder = AppColors.warmBorder;
                    if (fb != null) {
                      if (oIdx == fb.correctIndex) {
                        tileBg = const Color(0xFFDCFCE7);
                        tileBorder = AppColors.primaryGreen;
                      } else if (isSelected && !fb.isCorrect) {
                        tileBg = const Color(0xFFFEE2E2);
                        tileBorder = AppColors.error;
                      }
                    } else if (isSelected) {
                      tileBg = const Color(0xFFE5F6EC);
                      tileBorder = AppColors.primaryGreen;
                    }

                    return GestureDetector(
                      onTap: () =>
                          setState(() => _selectedAnswers[q.id] = oIdx),
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tileBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: tileBorder,
                            width: isSelected ? 1.6 : 1.0,
                          ),
                        ),
                        child: Text(
                          oText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  }),
                  if (fb != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${fb.isCorrect ? "✅" : "💡"} ${_quizInTelugu ? fb.explanationTe : fb.explanationEn}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: fb.isCorrect
                            ? AppColors.primaryGreenDark
                            : AppColors.terracottaDark,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
          if (result != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFECF8F0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryGreen),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Score: ${result.score}/${result.totalQuestions} (${result.percentage}%) • +${result.xpEarned} XP',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryGreenDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _quizInTelugu
                        ? result.encouragementTe
                        : result.encouragementEn,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          StitchButton(
            text: result == null ? 'Submit Practice Quiz' : 'Retake / Submit Again',
            icon: Icons.check_circle_rounded,
            isLoading: _isSubmittingQuiz,
            height: 46,
            onPressed: _selectedAnswers.length < dash.dailyQuiz.length
                ? () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please select an answer for all 3 questions!'),
                      ),
                    );
                  }
                : () async {
                    setState(() => _isSubmittingQuiz = true);
                    await ref
                        .read(educationProvider.notifier)
                        .submitQuiz(Map<String, int>.from(_selectedAnswers));
                    if (mounted) setState(() => _isSubmittingQuiz = false);
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildMilestonesCard(EducationDashboardModel dash) {
    return Depth3DCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      lipDepth: 3.5,
      enableHoverTilt: false,
      child: Column(
        children: dash.studyMilestones.map((m) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: m.completed
                  ? const Color(0xFFF3FAF5)
                  : const Color(0xFFFFFEFA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: m.completed
                    ? const Color(0xFFB3DFC2)
                    : AppColors.warmBorder,
              ),
            ),
            child: ListTile(
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              leading: Checkbox(
                value: m.completed,
                activeColor: AppColors.primaryGreen,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                onChanged: (_) =>
                    ref.read(educationProvider.notifier).toggleMilestone(m.id),
              ),
              title: Text(
                m.title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  decoration: m.completed ? TextDecoration.lineThrough : null,
                  color:
                      m.completed ? AppColors.textMuted : AppColors.textPrimary,
                ),
              ),
              subtitle: Text(
                '${m.titleTe} • ~${m.estimatedMinutes} min',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE9CA79)),
                ),
                child: Text(
                  '+${m.xpReward} XP',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCareerTrackCard(CareerTrackItemModel track) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Depth3DCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 18,
        lipDepth: 3.5,
        enableHoverTilt: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Tactile3DIconTile(
                  icon: Icons.workspace_premium_rounded,
                  size: 38,
                  iconSize: 20,
                  gradientColors: [Color(0xFF288AD2), Color(0xFF155E94)],
                  lipColor: Color(0xFF0D4068),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        track.titleTe,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.infoBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _trackMetaPill('⏱ ${track.durationLabel}'),
                _trackMetaPill('📅 ${track.nextIntakeLabel}'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              track.feeOrStipend,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryGreenDark,
              ),
            ),
            const SizedBox(height: 6),
            ...track.highlights.map(
              (h) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.terracotta,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        h,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trackMetaPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warmBorder),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  void _showEditProfileModal(EducationProfileModel profile) {
    String selectedGrade = profile.gradeLevel;
    bool isGirl = profile.isGirlStudent;
    final goalController = TextEditingController(text: profile.targetGoal);
    final incomeController =
        TextEditingController(text: '${profile.familyIncomeInr}');

    const grades = [
      ('class_10', 'Class 10 / SSC'),
      ('inter_12', 'Inter / 12th'),
      ('iti_diploma', 'ITI / Diploma'),
      ('ug_degree', 'UG / Degree'),
      ('skill_seeker', 'Job Seeker'),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Update Student / Youth Profile',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Lakshmi recalculates your eligible scholarships & career tracks immediately.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Academic Stage',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: grades.map((g) {
                    return StitchSelectableChip(
                      label: g.$2,
                      isSelected: selectedGrade == g.$1,
                      onSelected: () =>
                          setModalState(() => selectedGrade = g.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primaryGreen,
                  title: const Text(
                    'Match Girl Student Scholarships',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: const Text(
                    'Unlocks AICTE Pragati (₹50,000/yr)',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: isGirl,
                  onChanged: (v) => setModalState(() => isGirl = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: incomeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Annual Family Income (₹)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: goalController,
                  decoration: const InputDecoration(
                    labelText: 'Target Exam / Career Goal',
                  ),
                ),
                const SizedBox(height: 16),
                StitchButton(
                  text: 'Save & Match Scholarships',
                  icon: Icons.check_circle_rounded,
                  onPressed: () async {
                    final nav = Navigator.of(ctx);
                    await ref.read(educationProvider.notifier).updateProfile(
                          gradeLevel: selectedGrade,
                          targetGoal: goalController.text.trim().isEmpty
                              ? profile.targetGoal
                              : goalController.text.trim(),
                          familyIncomeInr:
                              int.tryParse(incomeController.text.trim()) ??
                                  profile.familyIncomeInr,
                          isGirlStudent: isGirl,
                        );
                    if (ctx.mounted) nav.pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
