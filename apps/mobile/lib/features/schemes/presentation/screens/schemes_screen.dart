import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/schemes/presentation/screens/scheme_tracker_screen.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/models/scheme_model.dart';
import 'package:villagenova/providers/scheme_provider.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_card.dart';

class SchemesScreen extends ConsumerStatefulWidget {
  const SchemesScreen({super.key});

  @override
  ConsumerState<SchemesScreen> createState() => _SchemesScreenState();
}

class _SchemesScreenState extends ConsumerState<SchemesScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(schemeProvider.notifier).fetchSchemesData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final schemeState = ref.watch(schemeProvider);
    final savedItems = schemeState.savedSchemes;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          title: const Text(
            'Schemes • ప్రభుత్వ పథకాలు',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          backgroundColor: AppColors.backgroundLight,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          actions: [
            const Padding(
              padding: EdgeInsets.only(right: 2),
              child: Center(
                child: StoryGuideAppBarButton(
                  screenId: StoryGuideScreenId.schemes,
                  compact: true,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SchemeTrackerScreen(initialTab: 0),
                  ),
                );
              },
              icon: const Icon(Icons.track_changes, size: 17, color: AppColors.primaryGreenDark),
              label: Text(
                'Tracker (${schemeState.trackedApplications.length})',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryGreenDark,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Re-evaluate Eligibility',
              onPressed: () => ref.read(schemeProvider.notifier).fetchSchemesData(),
            ),
          ],
          bottom: TabBar(
            labelColor: AppColors.primaryGreenDark,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primaryGreen,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: [
              Tab(text: 'For You (${schemeState.recommended.length})'),
              Tab(text: 'Explore (${schemeState.catalog.length})'),
              Tab(text: 'Saved (${savedItems.length})'),
            ],
          ),
        ),
        body: schemeState.status == SchemeLoadStatus.loading && schemeState.catalog.isEmpty
            ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
            : TabBarView(
                children: [
                  _buildForYouTab(schemeState),
                  _buildExploreTab(schemeState),
                  _buildSavedTab(savedItems),
                ],
              ),
      ),
    );
  }

  Widget _buildForYouTab(SchemeState schemeState) {
    return ListView(
      padding: const EdgeInsets.all(18.0),
      children: [
        const StoryCompanionBanner(
          screenId: StoryGuideScreenId.schemes,
        ),
        const SizedBox(height: 14),
        _buildEligibilitySummaryBanner(schemeState),
        const SizedBox(height: 12),
        _buildTrackerShortcutCard(schemeState),
        const SizedBox(height: 16),
        if (schemeState.recommended.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Center(
              child: Text(
                'No matching schemes found for current profile.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          ...schemeState.recommended.map((s) => _buildSchemeCard(s, showWhyBox: true)),
      ],
    );
  }

  Widget _buildExploreTab(SchemeState schemeState) {
    const categories = [
      {'key': 'all', 'label': 'All (25)'},
      {'key': 'agriculture', 'label': '🌾 Agriculture'},
      {'key': 'irrigation', 'label': '💧 Irrigation'},
      {'key': 'livestock', 'label': '🐄 Livestock'},
      {'key': 'education', 'label': '🎓 Education'},
      {'key': 'livelihood', 'label': '💼 Livelihood'},
      {'key': 'welfare', 'label': '🏥 Welfare'},
      {'key': 'credit', 'label': '🏦 Credit'},
    ];

    final filtered = schemeState.filteredExplore;

    return ListView(
      padding: const EdgeInsets.all(18.0),
      children: [
        TextField(
          controller: _searchController,
          onChanged: (v) => ref.read(schemeProvider.notifier).setSearchQuery(v),
          decoration: InputDecoration(
            hintText: 'Search PM-KISAN, Rythu Bharosa, Drip, NSP...',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: schemeState.searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      ref.read(schemeProvider.notifier).setSearchQuery('');
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: categories.map((cat) {
            final active = schemeState.selectedCategory == cat['key'];
            return ChoiceChip(
              label: Text(
                cat['label']!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? AppColors.primaryGreenDark : AppColors.textSecondary,
                ),
              ),
              selected: active,
              selectedColor: const Color(0xFFDCFCE7),
              backgroundColor: Colors.white,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              side: BorderSide(
                color: active ? AppColors.primaryGreenLight : const Color(0xFFE5E7EB),
              ),
              onSelected: (_) => ref.read(schemeProvider.notifier).setCategory(cat['key']!),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Center(
              child: Text(
                'No schemes match this filter.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          )
        else
          ...filtered.map((s) => _buildSchemeCard(s, showWhyBox: false)),
      ],
    );
  }

  Widget _buildSavedTab(List<SchemeItemModel> savedItems) {
    if (savedItems.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bookmark_border, size: 44, color: AppColors.textMuted),
              SizedBox(height: 10),
              Text(
                'No saved schemes yet.',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              SizedBox(height: 4),
              Text(
                'Bookmark schemes from For You or Explore to track your document checklists.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(18.0),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: const Row(
            children: [
              Icon(Icons.fact_check_outlined, color: AppColors.primaryGreenDark, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tap Document Checklist on any saved scheme to verify Aadhaar, Passbook & MeeSeva papers before visiting RBK.',
                  style: TextStyle(fontSize: 12, color: AppColors.primaryGreenDark, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        ...savedItems.map((s) => _buildSchemeCard(s, showWhyBox: true)),
      ],
    );
  }

  Widget _buildEligibilitySummaryBanner(SchemeState schemeState) {
    return StitchCard(
      backgroundColor: const Color(0xFFF0FDF4),
      borderColor: const Color(0xFFBBF7D0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.verified_user_outlined, color: AppColors.primaryGreenDark, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DETERMINISTIC ELIGIBILITY ENGINE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreenDark,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      schemeState.benefitHeadline.isNotEmpty
                          ? schemeState.benefitHeadline
                          : '${schemeState.eligibleCount} Direct Eligible Schemes Verified',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Validated against your landholding ceiling, active crop, irrigation source, and Telangana residency — zero hallucinated qualifications.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackerShortcutCard(SchemeState schemeState) {
    return StitchCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const SchemeTrackerScreen(initialTab: 0),
          ),
        );
      },
      backgroundColor: const Color(0xFFFFFBEB),
      borderColor: const Color(0xFFFDE68A),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.notifications_active_outlined, color: Color(0xFF92400E), size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Application Tracker & Voice Reminders',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  '${schemeState.trackedApplications.length} tracked • ${schemeState.reminders.length} voice reminders • ${schemeState.unreadNotificationsCount} unread alerts',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF92400E), fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Color(0xFF92400E)),
        ],
      ),
    );
  }

  Widget _buildSchemeCard(SchemeItemModel s, {required bool showWhyBox}) {
    final isEligible = s.eligibilityStatus == 'eligible';
    final isPotential = s.eligibilityStatus == 'potentially_eligible';
    final badgeBg = isEligible
        ? const Color(0xFFDCFCE7)
        : (isPotential ? const Color(0xFFFEF3C7) : const Color(0xFFF3F4F6));
    final badgeFg = isEligible
        ? AppColors.primaryGreenDark
        : (isPotential ? const Color(0xFF92400E) : AppColors.textMuted);
    final badgeLabel = isEligible
        ? 'ELIGIBLE ✓'
        : (isPotential ? 'POTENTIALLY RELEVANT' : 'CHECK CRITERIA');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: StitchCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeLabel,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: badgeFg),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${s.governmentLevel.toUpperCase()} • ${s.category.toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      if (s.trackingStatus != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'TRACKED • ${s.trackingStatus!.replaceAll('_', ' ').toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF7C3AED),
                            ),
                          ),
                        ),
                      if (s.hasActiveReminder)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '🔔 REMINDER',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    s.isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: s.isSaved ? AppColors.primaryGreen : AppColors.textSecondary,
                    size: 22,
                  ),
                  tooltip: s.isSaved ? 'Remove from Saved' : 'Save Scheme',
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final nowSaved = await ref.read(schemeProvider.notifier).toggleSave(s.schemeCode);
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            nowSaved
                                ? 'Saved "${s.title}" to your checklist!'
                                : 'Removed "${s.title}" from Saved.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              s.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 3),
            Text(
              s.department,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              s.benefitSummary,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryGreenDark),
            ),
            if (showWhyBox && s.whyRecommended.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  'Why Matched: ${s.whyRecommended}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textPrimary, height: 1.35),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              '📄 ${s.documentsReadyCount}/${s.documentsTotalCount} Docs Ready${s.deadlineLabel != null ? ' • ⏰ ${s.deadlineLabel}' : ''}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                TextButton.icon(
                  onPressed: () => _showSchemeChecklistSheet(s.schemeCode),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF0FDF4),
                    foregroundColor: AppColors.primaryGreenDark,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFFBBF7D0)),
                    ),
                  ),
                  icon: const Icon(Icons.checklist, size: 14),
                  label: const Text(
                    'Document Checklist',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => showTrackSchemeModal(
                    context,
                    ref,
                    schemeCode: s.schemeCode,
                    schemeTitle: s.title,
                    initialStatus: s.trackingStatus,
                    initialReference: s.trackingReference,
                    initialChannel: s.applicationMode,
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF3E8FF),
                    foregroundColor: const Color(0xFF7C3AED),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFFDDD6FE)),
                    ),
                  ),
                  icon: const Icon(Icons.track_changes, size: 14),
                  label: Text(
                    s.trackingStatus != null ? 'Update Tracker' : 'Track',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => showSetReminderModal(
                    context,
                    ref,
                    schemeCode: s.schemeCode,
                    schemeTitle: s.title,
                    deadlineLabel: s.deadlineLabel,
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFFFBEB),
                    foregroundColor: const Color(0xFF92400E),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFFFDE68A)),
                    ),
                  ),
                  icon: const Icon(Icons.notifications_active_outlined, size: 14),
                  label: Text(
                    s.hasActiveReminder ? 'Reminder Set' : 'Set Reminder',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSchemeChecklistSheet(String schemeCode) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer(
        builder: (modalCtx, modalRef, _) {
          final st = modalRef.watch(schemeProvider);
          final scheme = st.catalog.firstWhere(
            (item) => item.schemeCode == schemeCode,
            orElse: () => st.recommended.first,
          );
          final ready = scheme.checkedDocuments.length;
          final total = scheme.requiredDocuments.length;

          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Eligibility & Document Checklist',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$ready / $total Ready',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreenDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    scheme.title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    scheme.description,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'WHY THIS MATCHES YOUR PROFILE',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primaryGreenDark),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          scheme.whyRecommended,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Where to Apply: ${scheme.applicationMode}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'REQUIRED DOCUMENTS (TAP TO CHECK OFF)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  ...scheme.requiredDocuments.map((doc) {
                    final isChecked = scheme.checkedDocuments.contains(doc);
                    return CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppColors.primaryGreen,
                      value: isChecked,
                      title: Text(
                        doc,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          decoration: isChecked ? TextDecoration.lineThrough : null,
                          color: isChecked ? AppColors.textSecondary : AppColors.textPrimary,
                        ),
                      ),
                      onChanged: (val) {
                        modalRef.read(schemeProvider.notifier).toggleDocumentChecked(
                              schemeCode: scheme.schemeCode,
                              documentName: doc,
                              checked: val ?? false,
                            );
                      },
                    );
                  }),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            showTrackSchemeModal(
                              context,
                              ref,
                              schemeCode: scheme.schemeCode,
                              schemeTitle: scheme.title,
                              initialStatus: scheme.trackingStatus,
                              initialReference: scheme.trackingReference,
                              initialChannel: scheme.applicationMode,
                            );
                          },
                          icon: const Icon(Icons.track_changes, size: 15),
                          label: const Text('Track Application', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF7C3AED),
                            side: const BorderSide(color: Color(0xFFDDD6FE)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            showSetReminderModal(
                              context,
                              ref,
                              schemeCode: scheme.schemeCode,
                              schemeTitle: scheme.title,
                              deadlineLabel: scheme.deadlineLabel,
                            );
                          },
                          icon: const Icon(Icons.notifications_active_outlined, size: 15),
                          label: const Text('Set Reminder', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF92400E),
                            side: const BorderSide(color: Color(0xFFFDE68A)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  StitchButton(
                    text: 'Done',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
