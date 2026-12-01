import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/models/livestock_model.dart';
import 'package:villagenova/providers/livestock_provider.dart';
import 'package:villagenova/providers/scheme_provider.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_card.dart';

class MyLivestockView extends ConsumerStatefulWidget {
  const MyLivestockView({super.key});

  @override
  ConsumerState<MyLivestockView> createState() => _MyLivestockViewState();
}

class _MyLivestockViewState extends ConsumerState<MyLivestockView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(livestockProvider.notifier).fetchLivestockDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final lsState = ref.watch(livestockProvider);
    final dash = lsState.dashboard;

    if (lsState.status == LivestockLoadStatus.loading && dash == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryGreen),
      );
    }

    if (dash == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'Unable to load livestock dashboard.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () => ref.read(livestockProvider.notifier).fetchLivestockDashboard(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
        children: [
          const StoryCompanionBanner(
            screenId: StoryGuideScreenId.myLivestock,
          ),
          const SizedBox(height: 14),
          _buildHerdSummaryCard(dash),
          const SizedBox(height: 14),
          _buildQuickActionRow(dash),
          const SizedBox(height: 16),
          const Text(
            'MY HERD • పశువుల వివరాలు',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          ...dash.animals.map(_buildAnimalCard),
          const SizedBox(height: 14),
          _buildVaccinationScheduleSection(dash),
          const SizedBox(height: 16),
          _buildMilkYieldLedgerSection(dash),
          const SizedBox(height: 16),
          _buildFeedAndVetSafetyCard(dash),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildHerdSummaryCard(LivestockDashboardModel dash) {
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
                child: const Icon(Icons.pets_outlined, color: AppColors.primaryGreenDark, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CATTLE & DAIRY SPECIALIST',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreenDark,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${dash.herdSize} Animals • ${dash.todayTotalMilkLiters} L Today • ₹${dash.estimatedDailyDairyIncomeInr.toInt()} Dairy Est.',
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
          const Divider(height: 20, thickness: 1, color: Color(0xFFDCFCE7)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetric('Herd Size', '${dash.herdSize} (${dash.milkingAnimalsCount} milking)'),
              _buildMetric('7-Day Milk', '${dash.weeklyMilkLiters} L'),
              _buildMetric('Due Vaccines', '${dash.dueVaccinationsCount} alerts'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildQuickActionRow(LivestockDashboardModel dash) {
    final firstAnimal = dash.animals.isNotEmpty ? dash.animals.first : null;
    return Row(
      children: [
        Expanded(
          child: _buildActionTile(
            icon: Icons.add_circle_outline,
            label: '+ Animal',
            onTap: _showAddAnimalModal,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildActionTile(
            icon: Icons.water_drop_outlined,
            label: '🥛 Log Milk',
            onTap: () => _showLogMilkModal(dash.animals, preselectedId: firstAnimal?.id),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildActionTile(
            icon: Icons.vaccines_outlined,
            label: '💉 Alert',
            onTap: () async {
              if (firstAnimal == null) return;
              final messenger = ScaffoldMessenger.of(context);
              final script = await ref
                  .read(livestockProvider.notifier)
                  .scheduleVaccinationReminder(livestockId: firstAnimal.id);
              ref.read(schemeProvider.notifier).fetchSchemesData();
              if (mounted) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      script != null && script.isNotEmpty
                          ? '🔊 Telugu vaccine reminder sent to Voice Alerts!'
                          : 'Vaccination reminder scheduled.',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildActionTile(
            icon: Icons.emergency_outlined,
            label: '🚑 1962 Vet',
            accentColor: const Color(0xFFDC2626),
            onTap: _showVetEmergencyModal,
          ),
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color accentColor = AppColors.primaryGreen,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 19, color: accentColor),
            const SizedBox(height: 4),
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimalCard(LivestockAnimalModel animal) {
    final emoji = _speciesEmoji(animal.species);
    final isDue = animal.nextVaccineStatus == 'due_soon' || animal.nextVaccineStatus == 'overdue';
    final target = animal.dailyMilkTargetLiters;
    final ratio = target > 0 ? (animal.todayMilkLiters / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: StitchCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            animal.animalName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              animal.lactationStage.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryGreenDark,
                              ),
                            ),
                          ),
                          if (isDue)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'VACCINE DUE',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${animal.breed} ${animal.species.toUpperCase()} • ${animal.ageMonths}m${animal.tagNumber.isNotEmpty ? ' • Tag ${animal.tagNumber}' : ''}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (target > 0 || animal.todayMilkLiters > 0) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Today Milk: ${animal.todayMilkLiters} L',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryGreenDark),
                  ),
                  Text(
                    'Target: $target L/day',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                ),
              ),
            ],
            if (animal.nextVaccineName != null) ...[
              const SizedBox(height: 9),
              Text(
                '💉 Next: ${animal.nextVaccineName}${animal.nextVaccineDueDate != null ? ' (Due ${animal.nextVaccineDueDate})' : ''}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
            ],
            if (animal.notes != null && animal.notes!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                animal.notes!,
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                TextButton.icon(
                  onPressed: () {
                    final dash = ref.read(livestockProvider).dashboard;
                    if (dash != null) {
                      _showLogMilkModal(dash.animals, preselectedId: animal.id);
                    }
                  },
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
                  icon: const Icon(Icons.water_drop_outlined, size: 14),
                  label: const Text('+ Log Milk', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final script = await ref
                        .read(livestockProvider.notifier)
                        .scheduleVaccinationReminder(livestockId: animal.id);
                    ref.read(schemeProvider.notifier).fetchSchemesData();
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            script != null && script.isNotEmpty
                                ? '🔊 Voice reminder scheduled for ${animal.animalName}!'
                                : 'Vaccine reminder scheduled for ${animal.animalName}.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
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
                  label: const Text('Set Vaccine Reminder', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVaccinationScheduleSection(LivestockDashboardModel dash) {
    return StitchCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.vaccines_outlined, color: AppColors.primaryGreenDark, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'NADCP Vaccination & Deworming Schedule',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (dash.vaccinationSchedule.isEmpty)
            const Text('All scheduled vaccinations are up to date.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
          else
            ...dash.vaccinationSchedule.take(5).map((vac) {
              final isUrgent = vac.status == 'overdue' || vac.status == 'due_soon';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: isUrgent ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isUrgent ? const Color(0xFFFDE68A) : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isUrgent ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${vac.animalName.toUpperCase()} • ${vac.daysUntilDue < 0 ? 'OVERDUE' : 'IN ${vac.daysUntilDue}d'}',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: isUrgent ? const Color(0xFF92400E) : AppColors.primaryGreenDark,
                            ),
                          ),
                        ),
                        if (vac.isFreeNadcp)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDBEAFE),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'FREE GOVT NADCP',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF1D4ED8)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      vac.vaccineName,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${vac.diseaseProtected} • Due ${vac.dueDate}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vac.administrationNotes,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final ok = await ref.read(livestockProvider.notifier).markVaccinationDone(
                                  livestockId: vac.livestockId,
                                  vaccineCode: vac.vaccineCode,
                                  vaccineName: vac.vaccineName,
                                );
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? '✓ Recorded ${vac.vaccineName} for ${vac.animalName}; next booster date updated!'
                                        : 'Updated vaccination status.',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryGreenDark,
                            side: const BorderSide(color: Color(0xFFBBF7D0)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.check_circle_outline, size: 14),
                          label: const Text('Mark Completed', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await ref.read(livestockProvider.notifier).scheduleVaccinationReminder(
                                  livestockId: vac.livestockId,
                                  vaccineCode: vac.vaccineCode,
                                );
                            ref.read(schemeProvider.notifier).fetchSchemesData();
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text('🔊 Scheduled voice alert for ${vac.animalName} (${vac.vaccineName})!'),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF92400E),
                            side: const BorderSide(color: Color(0xFFFDE68A)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.volume_up_outlined, size: 14),
                          label: const Text('Voice Alert', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMilkYieldLedgerSection(LivestockDashboardModel dash) {
    return StitchCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '🥛 Daily Milk Yield Ledger (Vijaya Dairy)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
              ),
              TextButton(
                onPressed: () => _showLogMilkModal(dash.animals),
                child: const Text(
                  '+ Add Log',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primaryGreenDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (dash.recentMilkLogs.isEmpty)
            const Text('No milk pouring entries logged yet.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
          else
            ...dash.recentMilkLogs.take(5).map((entry) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${entry.animalName} • ${entry.milkLiters} L (${entry.milkingSession})',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                          Text(
                            '${entry.fatPercentage != null ? 'Fat ${entry.fatPercentage}% • ' : ''}Includes ₹4/L TS Dairy Bonus',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${entry.estimatedPayoutInr.toInt()}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreenDark,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildFeedAndVetSafetyCard(LivestockDashboardModel dash) {
    return StitchCard(
      backgroundColor: const Color(0xFFFEF2F2),
      borderColor: const Color(0xFFFECACA),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🌾 SEASONAL RATION & 1962 PASHU SANJEEVANI',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFFB91C1C), letterSpacing: 0.6),
          ),
          const SizedBox(height: 6),
          Text(
            dash.seasonalFeedSummary,
            style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.35, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            '🚑 Emergency Vet Helpline: Dial 1962 (Free Doorstep Mobile Veterinary Ambulance). Never use unprescribed antibiotics or banned oxytocin.',
            style: TextStyle(fontSize: 11, color: Color(0xFF991B1B), height: 1.35),
          ),
        ],
      ),
    );
  }

  void _showAddAnimalModal() {
    final nameController = TextEditingController();
    final breedController = TextEditingController(text: 'Murrah');
    final ageController = TextEditingController(text: '36');
    final targetController = TextEditingController(text: '8.5');
    final tagController = TextEditingController();
    String species = 'buffalo';
    String stage = 'milking';

    showModalBottomSheet(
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
                  'Register Livestock Profile',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Auto-generates ICAR/NADCP FMD, HS, BQ & Deworming schedule.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: const [
                    ('buffalo', '🐃 Buffalo'),
                    ('cow', '🐄 Cow'),
                    ('goat', '🐐 Goat'),
                    ('sheep', '🐑 Sheep'),
                  ].map((item) {
                    final active = species == item.$1;
                    return ChoiceChip(
                      label: Text(item.$2),
                      selected: active,
                      selectedColor: const Color(0xFFDCFCE7),
                      onSelected: (_) {
                        setModalState(() {
                          species = item.$1;
                          if (species == 'cow') breedController.text = 'Gir Cross';
                          if (species == 'buffalo') breedController.text = 'Murrah';
                          if (species == 'goat') breedController.text = 'Osmanabadi';
                          if (species == 'sheep') breedController.text = 'Deccani';
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Animal Name (e.g. Nandini, Ganga)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: breedController,
                        decoration: const InputDecoration(
                          labelText: 'Breed',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: ageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Age (Months)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: const [
                    ('milking', 'Milking'),
                    ('pregnant', 'Pregnant'),
                    ('dry', 'Dry'),
                    ('calf', 'Calf'),
                  ].map((item) {
                    final active = stage == item.$1;
                    return ChoiceChip(
                      label: Text(item.$2),
                      selected: active,
                      selectedColor: const Color(0xFFDCFCE7),
                      onSelected: (_) => setModalState(() => stage = item.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: targetController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Daily Milk Target (L)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: tagController,
                        decoration: const InputDecoration(
                          labelText: 'Ear Tag ID (Optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                StitchButton(
                  text: 'Save Animal & Generate Schedule',
                  onPressed: () async {
                    final name = nameController.text.trim().isEmpty
                        ? 'Nandini'
                        : nameController.text.trim();
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.of(ctx).pop();
                    final ok = await ref.read(livestockProvider.notifier).registerAnimal(
                          animalName: name,
                          species: species,
                          breed: breedController.text.trim().isEmpty ? 'Murrah' : breedController.text.trim(),
                          ageMonths: int.tryParse(ageController.text) ?? 36,
                          lactationStage: stage,
                          dailyMilkTargetLiters: double.tryParse(targetController.text) ?? 8.0,
                          tagNumber: tagController.text,
                        );
                    ref.read(schemeProvider.notifier).fetchSchemesData();
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? '🐄 Registered "$name" and generated NADCP vaccine schedule!'
                                : 'Saved animal locally.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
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

  void _showLogMilkModal(List<LivestockAnimalModel> animals, {String? preselectedId}) {
    if (animals.isEmpty) return;
    String selectedId = preselectedId ?? animals.first.id;
    String session = 'morning';
    final litersController = TextEditingController(text: '4.8');
    final fatController = TextEditingController(text: '7.2');

    showModalBottomSheet(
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
                  'Log Daily Milk Yield',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: animals.map((a) {
                    final active = selectedId == a.id;
                    return ChoiceChip(
                      label: Text(a.animalName),
                      selected: active,
                      selectedColor: const Color(0xFFDCFCE7),
                      onSelected: (_) => setModalState(() => selectedId = a.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: const [
                    ('morning', '🌅 Morning'),
                    ('evening', '🌇 Evening'),
                  ].map((s) {
                    final active = session == s.$1;
                    return ChoiceChip(
                      label: Text(s.$2),
                      selected: active,
                      selectedColor: const Color(0xFFFEF3C7),
                      onSelected: (_) => setModalState(() => session = s.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: litersController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Milk Yield (Liters)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: fatController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Fat % (SNF/Fat)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                StitchButton(
                  text: 'Save Milk Yield Entry',
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.of(ctx).pop();
                    final entry = await ref.read(livestockProvider.notifier).logMilkYield(
                          livestockId: selectedId,
                          milkLiters: double.tryParse(litersController.text) ?? 4.5,
                          milkingSession: session,
                          fatPercentage: double.tryParse(fatController.text) ?? 7.0,
                        );
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            entry != null
                                ? '🥛 Logged ${entry.milkLiters} L — Est. Vijaya Dairy payout: ₹${entry.estimatedPayoutInr.toInt()}!'
                                : 'Milk yield entry recorded.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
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

  void _showVetEmergencyModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.emergency, color: Color(0xFFDC2626), size: 24),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '1962 Pashu Sanjeevani Vet Emergency',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📞 Toll-Free Helpline: 1962 (24x7 Dispatch)',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFFB91C1C)),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Free doorstep Mobile Veterinary Ambulance & Mandal Veterinary Hospital Vikarabad.',
                      style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'SAFE FIRST-AID WHILE AWAITING VET',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.textMuted),
              ),
              const SizedBox(height: 6),
              const Text(
                '• Acute Bloat: Keep animal standing upright, stop green legume feed immediately, and call 1962.\n'
                '• Mouth / Hoof Blisters (FMD): Isolate from healthy herd immediately; wash gently with mild alum / permanganate water.\n'
                '• Calving Emergency: Keep in clean dry bedding; never pull forcefully with ropes.\n'
                '• STRICT SAFETY: Never inject unprescribed antibiotics or banned oxytocin.',
                style: TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.45),
              ),
              const SizedBox(height: 14),
              StitchButton(
                text: 'Close',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _speciesEmoji(String species) {
    switch (species.toLowerCase()) {
      case 'cow':
        return '🐄';
      case 'goat':
        return '🐐';
      case 'sheep':
        return '🐑';
      default:
        return '🐃';
    }
  }
}
