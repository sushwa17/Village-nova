import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/models/scheme_model.dart';
import 'package:villagenova/providers/scheme_provider.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_card.dart';

class SchemeTrackerScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const SchemeTrackerScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<SchemeTrackerScreen> createState() => _SchemeTrackerScreenState();
}

class _SchemeTrackerScreenState extends ConsumerState<SchemeTrackerScreen> {
  String _selectedVoiceLang = 'te';
  String? _playingAudioId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(schemeProvider.notifier).fetchSchemesData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final schemeState = ref.watch(schemeProvider);

    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab.clamp(0, 1),
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          title: const Text(
            'Application Tracker • దరఖాస్తులు',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
          ),
          backgroundColor: AppColors.backgroundLight,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          actions: [
            const Padding(
              padding: EdgeInsets.only(right: 2),
              child: Center(
                child: StoryGuideAppBarButton(
                  screenId: StoryGuideScreenId.schemeTracker,
                  compact: true,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh Tracker & Alerts',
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
              Tab(text: 'Applications (${schemeState.trackedApplications.length})'),
              Tab(
                text: schemeState.unreadNotificationsCount > 0
                    ? 'Voice Alerts (${schemeState.unreadNotificationsCount} new)'
                    : 'Voice Alerts (${schemeState.notifications.length})',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildApplicationsTab(schemeState),
            _buildAlertsAndRemindersTab(schemeState),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicationsTab(SchemeState schemeState) {
    return ListView(
      padding: const EdgeInsets.all(18.0),
      children: [
        const StoryCompanionBanner(
          screenId: StoryGuideScreenId.schemeTracker,
        ),
        const SizedBox(height: 14),
        _buildTrackerOverviewBanner(schemeState),
        const SizedBox(height: 14),
        if (schemeState.trackedApplications.isEmpty)
          StitchCard(
            child: Column(
              children: [
                const Icon(Icons.assignment_turned_in_outlined, size: 42, color: AppColors.textMuted),
                const SizedBox(height: 10),
                const Text(
                  'No tracked scheme applications yet.',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap "Track" on any scheme to monitor MeeSeva/RBK progress stages and deadline reminders.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                StitchButton(
                  text: 'Start Tracking PM-KISAN',
                  onPressed: () => showTrackSchemeModal(
                    context,
                    ref,
                    schemeCode: 'pm_kisan',
                    schemeTitle: 'PM-KISAN Samman Nidhi (17th Installment)',
                  ),
                ),
              ],
            ),
          )
        else
          ...schemeState.trackedApplications.map(_buildTrackedApplicationCard),
      ],
    );
  }

  Widget _buildTrackerOverviewBanner(SchemeState schemeState) {
    final submittedOrAbove = schemeState.trackedApplications
        .where((a) => a.status != 'preparing_docs')
        .length;

    return StitchCard(
      backgroundColor: const Color(0xFFF0FDF4),
      borderColor: const Color(0xFFBBF7D0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.track_changes, color: AppColors.primaryGreenDark, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SCHEME APPLICATION TRACKER',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreenDark,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${schemeState.trackedApplications.length} Active • $submittedOrAbove Submitted • ${schemeState.reminders.length} Reminders',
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
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildLangChip('te', 'తెలుగు'),
              _buildLangChip('hi', 'हिन्दी'),
              _buildLangChip('en', 'English'),
              ElevatedButton.icon(
                onPressed: schemeState.isGeneratingAlerts
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final digest = await ref
                            .read(schemeProvider.notifier)
                            .generateDeadlineAlerts(language: _selectedVoiceLang);
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                digest != null && digest.isNotEmpty
                                    ? '🔊 AI Deadline Voice Alerts generated!'
                                    : 'Deadline alerts refreshed.',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: Icon(
                  schemeState.isGeneratingAlerts ? Icons.hourglass_top : Icons.record_voice_over,
                  size: 15,
                ),
                label: Text(
                  schemeState.isGeneratingAlerts ? 'Generating...' : 'Generate AI Voice Alerts',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLangChip(String code, String label) {
    final active = _selectedVoiceLang == code;
    return ChoiceChip(
      label: Text(
        label,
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
      side: BorderSide(color: active ? AppColors.primaryGreen : const Color(0xFFE5E7EB)),
      onSelected: (_) => setState(() => _selectedVoiceLang = code),
    );
  }

  Widget _buildTrackedApplicationCard(SchemeApplicationModel app) {
    final statusColor = _statusColor(app.status);
    final statusBg = _statusBgColor(app.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: StitchCard(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                          color: statusBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${app.statusLabel.toUpperCase()} • ${app.progressPercent}%',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                      if (app.referenceNumber != null && app.referenceNumber!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'REF: ${app.referenceNumber}',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      if (app.hasActiveReminder)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '🔔 VOICE REMINDER',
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
              ],
            ),
            const SizedBox(height: 8),
            Text(
              app.schemeTitle,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 2),
            Text(
              '${app.submissionChannel}${app.deadlineLabel != null ? ' • ⏰ Due ${app.deadlineLabel}' : ''}',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (app.progressPercent.clamp(0, 100)) / 100.0,
                minHeight: 7,
                backgroundColor: const Color(0xFFE5E7EB),
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
            const SizedBox(height: 10),
            // 5-Stage Visual Stepper
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: app.timelineSteps.map((step) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: step.isCurrent
                        ? const Color(0xFFDCFCE7)
                        : (step.completed ? const Color(0xFFF0FDF4) : const Color(0xFFF9FAFB)),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: step.isCurrent
                          ? AppColors.primaryGreen
                          : (step.completed ? const Color(0xFFBBF7D0) : const Color(0xFFE5E7EB)),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        step.completed ? Icons.check_circle : Icons.radio_button_unchecked,
                        size: 13,
                        color: step.completed ? AppColors.primaryGreenDark : AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        step.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: step.isCurrent ? FontWeight.w800 : FontWeight.w600,
                          color: step.completed ? AppColors.primaryGreenDark : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Next Step: ${app.nextStepLabel}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                  ),
                  if (app.notes != null && app.notes!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Notes: ${app.notes}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () => showTrackSchemeModal(
                    context,
                    ref,
                    schemeCode: app.schemeCode,
                    schemeTitle: app.schemeTitle,
                    initialStatus: app.status,
                    initialReference: app.referenceNumber,
                    initialChannel: app.submissionChannel,
                    initialNotes: app.notes,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.edit_note, size: 15),
                  label: const Text('Update Status', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
                OutlinedButton.icon(
                  onPressed: () => showSetReminderModal(
                    context,
                    ref,
                    schemeCode: app.schemeCode,
                    schemeTitle: app.schemeTitle,
                    deadlineLabel: app.deadlineLabel,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF92400E),
                    backgroundColor: const Color(0xFFFFFBEB),
                    side: const BorderSide(color: Color(0xFFFDE68A)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.notifications_active_outlined, size: 15),
                  label: Text(
                    app.hasActiveReminder ? 'Edit Reminder' : 'Set Reminder',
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

  Widget _buildAlertsAndRemindersTab(SchemeState schemeState) {
    return ListView(
      padding: const EdgeInsets.all(18.0),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'SCHEDULED VOICE REMINDERS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            if (schemeState.unreadNotificationsCount > 0)
              TextButton(
                onPressed: () => ref.read(schemeProvider.notifier).markAllNotificationsRead(),
                child: const Text(
                  'Mark all read',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryGreenDark),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (schemeState.reminders.isEmpty)
          StitchCard(
            child: Column(
              children: [
                const Text(
                  'No active voice reminders scheduled yet.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                StitchButton(
                  text: 'Set Rythu Bharosa Voice Reminder',
                  onPressed: () => showSetReminderModal(
                    context,
                    ref,
                    schemeCode: 'rythu_bharosa',
                    schemeTitle: 'Telangana Rythu Bharosa Investment Support',
                    deadlineLabel: '31 Jan 2027',
                  ),
                ),
              ],
            ),
          )
        else
          ...schemeState.reminders.map(_buildReminderCard),
        const SizedBox(height: 18),
        const Text(
          'NOTIFICATIONS INBOX (SCHEMES & VILLAGE)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 8),
        if (schemeState.notifications.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20.0),
            child: Center(
              child: Text('All caught up! No notifications yet.', style: TextStyle(color: AppColors.textSecondary)),
            ),
          )
        else
          ...schemeState.notifications.map(_buildNotificationCard),
      ],
    );
  }

  Widget _buildReminderCard(SchemeReminderModel rem) {
    final isPlaying = _playingAudioId == rem.id;
    final langLabel = rem.language == 'te'
        ? 'తెలుగు VOICE'
        : (rem.language == 'hi' ? 'हिन्दी VOICE' : 'ENGLISH VOICE');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: StitchCard(
        backgroundColor: const Color(0xFFFFFBEB),
        borderColor: const Color(0xFFFDE68A),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '🔊 $langLabel • ${rem.daysBeforeDeadline}d BEFORE',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                  tooltip: 'Cancel Reminder',
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  onPressed: () => ref.read(schemeProvider.notifier).cancelReminder(rem.id),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              rem.schemeTitle,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                rem.voiceScript,
                style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _playingAudioId = isPlaying ? null : rem.id;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPlaying ? const Color(0xFF92400E) : AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: Icon(isPlaying ? Icons.stop_circle_outlined : Icons.volume_up, size: 15),
                  label: Text(
                    isPlaying ? 'Playing Voice Alert...' : 'Listen Voice Alert',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Channel: ${rem.channel.replaceAll('_', ' ')}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard(AppNotificationModel notif) {
    final isPlaying = _playingAudioId == notif.id;
    final isUrgent = notif.priority == 'critical' || notif.priority == 'high';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: StitchCard(
        onTap: () {
          if (!notif.isRead) {
            ref.read(schemeProvider.notifier).markNotificationRead(notif.id);
          }
        },
        backgroundColor: notif.isRead ? Colors.white : const Color(0xFFF0FDF4),
        borderColor: notif.isRead ? const Color(0xFFE5E7EB) : const Color(0xFFBBF7D0),
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!notif.isRead)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: isUrgent ? const Color(0xFFFEE2E2) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${notif.domain.toUpperCase()} • ${notif.priority.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: isUrgent ? const Color(0xFFB91C1C) : AppColors.textSecondary,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  notif.isRead ? 'Read' : 'Tap to mark read',
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              notif.title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 3),
            Text(
              notif.body,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
            ),
            if (notif.voiceScript != null && notif.voiceScript!.isNotEmpty) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _playingAudioId = isPlaying ? null : notif.id;
                  });
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isPlaying ? Icons.graphic_eq : Icons.volume_up_outlined,
                        size: 16,
                        color: AppColors.primaryGreenDark,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          notif.voiceScript!,
                          style: const TextStyle(fontSize: 11, color: AppColors.textPrimary, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'disbursed':
      case 'approved':
        return AppColors.primaryGreenDark;
      case 'under_verification':
        return const Color(0xFF1D4ED8);
      case 'submitted':
        return const Color(0xFF7C3AED);
      default:
        return const Color(0xFF92400E);
    }
  }

  Color _statusBgColor(String status) {
    switch (status) {
      case 'disbursed':
      case 'approved':
        return const Color(0xFFDCFCE7);
      case 'under_verification':
        return const Color(0xFFDBEAFE);
      case 'submitted':
        return const Color(0xFFF3E8FF);
      default:
        return const Color(0xFFFEF3C7);
    }
  }
}

/// Reusable Week 17 modal to start tracking or update status of a scheme application.
Future<void> showTrackSchemeModal(
  BuildContext context,
  WidgetRef ref, {
  required String schemeCode,
  required String schemeTitle,
  String? initialStatus,
  String? initialReference,
  String? initialChannel,
  String? initialNotes,
}) async {
  String selectedStatus = initialStatus ?? 'submitted';
  final refController = TextEditingController(text: initialReference ?? '');
  final channelController = TextEditingController(text: initialChannel ?? 'Rythu Bharosa Kendra (RBK) / MeeSeva');
  final notesController = TextEditingController(text: initialNotes ?? '');

  const stages = [
    ('preparing_docs', 'Preparing Docs'),
    ('submitted', 'Submitted'),
    ('under_verification', 'Under Verification'),
    ('approved', 'Approved'),
    ('disbursed', 'Benefit Credited'),
  ];

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                'Track Scheme Application',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                schemeTitle,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryGreenDark),
              ),
              const SizedBox(height: 12),
              const Text(
                'APPLICATION STAGE',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: stages.map((st) {
                  final active = selectedStatus == st.$1;
                  return ChoiceChip(
                    label: Text(
                      st.$2,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        color: active ? AppColors.primaryGreenDark : AppColors.textSecondary,
                      ),
                    ),
                    selected: active,
                    selectedColor: const Color(0xFFDCFCE7),
                    onSelected: (_) => setModalState(() => selectedStatus = st.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: refController,
                decoration: const InputDecoration(
                  labelText: 'MeeSeva / RBK Acknowledgement Reference No.',
                  hintText: 'e.g. TS-RBK-2026-4410',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: channelController,
                decoration: const InputDecoration(
                  labelText: 'Submission Centre / Portal',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (AEO Visit / Document Verification)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              StitchButton(
                text: 'Save Application Progress',
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.of(ctx).pop();
                  final tracked = await ref.read(schemeProvider.notifier).trackSchemeApplication(
                        schemeCode: schemeCode,
                        status: selectedStatus,
                        referenceNumber: refController.text,
                        submissionChannel: channelController.text,
                        notes: notesController.text,
                      );
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        tracked != null
                            ? '📋 Tracked "${tracked.schemeTitle}" as ${tracked.statusLabel}!'
                            : 'Updated application progress.',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Reusable Week 17 "Set Reminder" modal scheduling push + localized Telugu/Hindi/English voice alerts.
Future<void> showSetReminderModal(
  BuildContext context,
  WidgetRef ref, {
  required String schemeCode,
  required String schemeTitle,
  String? deadlineLabel,
}) async {
  int daysBefore = 7;
  String language = 'te';
  String channel = 'push_and_voice';
  final noteController = TextEditingController();
  SchemeReminderModel? createdReminder;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                'Set Deadline & Voice Reminder',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                '$schemeTitle${deadlineLabel != null ? ' • Due $deadlineLabel' : ''}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryGreenDark),
              ),
              const SizedBox(height: 12),
              const Text(
                'REMIND ME BEFORE DEADLINE',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [3, 7, 14].map((d) {
                  final active = daysBefore == d;
                  return ChoiceChip(
                    label: Text('$d Days Before'),
                    selected: active,
                    selectedColor: const Color(0xFFDCFCE7),
                    onSelected: (_) => setModalState(() => daysBefore = d),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              const Text(
                'VOICE ALERT LANGUAGE',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: const [
                  ('te', 'తెలుగు (Telugu)'),
                  ('hi', 'हिन्दी (Hindi)'),
                  ('en', 'English'),
                ].map((item) {
                  final active = language == item.$1;
                  return ChoiceChip(
                    label: Text(item.$2),
                    selected: active,
                    selectedColor: const Color(0xFFDCFCE7),
                    onSelected: (_) => setModalState(() => language = item.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              const Text(
                'DELIVERY CHANNEL',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: const [
                  ('push_and_voice', '🔊 Voice + Push'),
                  ('voice', '📞 Voice Alert'),
                  ('push', '🔔 App Push'),
                  ('sms', '💬 SMS'),
                ].map((item) {
                  final active = channel == item.$1;
                  return ChoiceChip(
                    label: Text(item.$2),
                    selected: active,
                    selectedColor: const Color(0xFFFEF3C7),
                    onSelected: (_) => setModalState(() => channel = item.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'Optional Reminder Note (e.g. Bring original passbook)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (createdReminder case final activeRem?) ...[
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
                        '🔊 GENERATED SPOKEN VOICE REMINDER',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primaryGreenDark),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeRem.voiceScript,
                        style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              StitchButton(
                text: createdReminder == null ? 'Schedule Voice Reminder' : 'Done',
                onPressed: () async {
                  if (createdReminder != null) {
                    Navigator.of(ctx).pop();
                    return;
                  }
                  final messenger = ScaffoldMessenger.of(context);
                  final res = await ref.read(schemeProvider.notifier).setSchemeReminder(
                        schemeCode: schemeCode,
                        daysBeforeDeadline: daysBefore,
                        channel: channel,
                        language: language,
                        customNote: noteController.text,
                      );
                  if (res != null) {
                    setModalState(() => createdReminder = res);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('🔔 Voice reminder scheduled for $schemeTitle!'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  } else if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
