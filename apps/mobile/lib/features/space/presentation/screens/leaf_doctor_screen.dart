import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/models/farm_model.dart';
import 'package:villagenova/providers/auth_provider.dart';
import 'package:villagenova/providers/farm_provider.dart';
import 'package:villagenova/widgets/stitch_button.dart';

class LeafDoctorScreen extends ConsumerStatefulWidget {
  const LeafDoctorScreen({super.key});

  @override
  ConsumerState<LeafDoctorScreen> createState() => _LeafDoctorScreenState();
}

class _LeafDoctorScreenState extends ConsumerState<LeafDoctorScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _symptomController = TextEditingController();

  Uint8List? _selectedImageBytes;
  String? _selectedFileName;
  String _selectedMimeType = 'image/jpeg';
  late String _selectedCrop;
  String? _selectedPreset;
  LeafDoctorDiagnosisModel? _diagnosis;
  bool _isAnalyzing = false;

  static const List<String> _apCrops = [
    'Paddy',
    'Chilli',
    'Cotton',
    'Groundnut',
    'Tomato',
    'Banana',
    'Mango',
    'Maize',
    'Sugarcane',
    'Black Gram',
    'Red Gram',
    'Turmeric',
    'Coconut',
    'Soybean',
  ];

  static const List<Map<String, String>> _symptomPresets = [
    {
      'id': 'healthy',
      'label': 'Healthy Green Leaf',
      'text': 'Healthy dark green leaf canopy with no spots or pests.',
    },
    {
      'id': 'yellowing',
      'label': 'Yellowing / Mosaic',
      'text': 'Yellow mosaic mottling and chlorosis on leaves with small whiteflies.',
    },
    {
      'id': 'blight',
      'label': 'Brown Spots / Blight',
      'text': 'Dark brown necrotic leaf spots, blight lesions, and rust pustules.',
    },
    {
      'id': 'curl',
      'label': 'Leaf Curl / Thrips',
      'text': 'Upward leaf curling, silvery streaks, and thrips damage on shoots.',
    },
    {
      'id': 'pest_detected',
      'label': 'Caterpillar / Holes',
      'text': 'Chewed leaf margins and caterpillar feeding holes on foliage.',
    },
    {
      'id': 'mildew',
      'label': 'White Powdery Coating',
      'text': 'White chalky powdery mildew coating across leaf surface.',
    },
  ];

  @override
  void initState() {
    super.initState();
    final memberCrop = ref.read(authProvider).resident?.primaryCrop ?? 'Paddy';
    _selectedCrop = _apCrops.contains(memberCrop) ? memberCrop : 'Paddy';
    _diagnosis = ref.read(farmProvider).latestDiagnosis;
  }

  @override
  void dispose() {
    _symptomController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final lower = file.name.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg');
      if (!mounted) return;
      setState(() {
        _selectedImageBytes = bytes;
        _selectedFileName = file.name;
        _selectedMimeType = mime;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not access image picker: $e')),
      );
    }
  }

  Future<void> _runDiagnosis() async {
    final note = _symptomController.text.trim();
    if (_selectedImageBytes == null && note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload a leaf photo or describe the observed symptoms first.'),
        ),
      );
      return;
    }

    setState(() => _isAnalyzing = true);
    final b64 = _selectedImageBytes != null ? base64Encode(_selectedImageBytes!) : null;
    final result = await ref.read(farmProvider.notifier).diagnoseLeaf(
          symptomText: note.isNotEmpty ? note : 'Uploaded leaf photo',
          cropName: _selectedCrop,
          severityHint: _selectedPreset,
          imageBase64: b64,
          imageMimeType: _selectedMimeType,
        );
    if (!mounted) return;
    setState(() {
      _diagnosis = result;
      _isAnalyzing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Leaf Doctor',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Photo Upload / Preview Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '1. Upload or Capture Leaf Photo',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Take a clear close-up photo in natural daylight for instant visual AI & pixel pathology analysis.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => _pickPhoto(ImageSource.gallery),
                    child: Container(
                      height: 190,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F6F4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _selectedImageBytes != null
                              ? AppColors.primaryGreen
                              : const Color(0xFFD1D5DB),
                          width: 1.5,
                        ),
                      ),
                      child: _selectedImageBytes != null
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    _selectedImageBytes!,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: GestureDetector(
                                    onTap: () => setState(() {
                                      _selectedImageBytes = null;
                                      _selectedFileName = null;
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close, color: Colors.white, size: 18),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      _selectedFileName ?? 'Leaf photo ready',
                                      style: const TextStyle(color: Colors.white, fontSize: 11),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 38,
                                  color: AppColors.primaryGreen,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Tap to Upload Leaf Photo',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Supports JPG, PNG, WebP from camera or gallery',
                                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('Choose Photo'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Use Camera'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. Crop & Optional Symptoms Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '2. Select Crop & Symptoms',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedCrop,
                    decoration: InputDecoration(
                      labelText: 'Crop Name',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    items: _apCrops
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCrop = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Quick Symptom Tags (optional if photo uploaded):',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _symptomPresets.map((preset) {
                      final selected = _selectedPreset == preset['id'];
                      return ChoiceChip(
                        label: Text(preset['label']!),
                        selected: selected,
                        selectedColor: const Color(0xFFE9F6EE),
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _selectedPreset = preset['id'];
                              _symptomController.text = preset['text']!;
                            } else {
                              _selectedPreset = null;
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _symptomController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Describe Symptoms (Optional)',
                      hintText: 'e.g. Yellow spots on lower leaves, curling tips, tiny white insects...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  StitchButton(
                    text: _isAnalyzing ? 'Analyzing Leaf...' : 'Diagnose Crop Now',
                    icon: Icons.biotech_rounded,
                    isLoading: _isAnalyzing,
                    onPressed: _isAnalyzing ? null : _runDiagnosis,
                  ),
                ],
              ),
            ),

            // 3. Diagnosis Report Result Card
            if (_diagnosis != null) ...[
              const SizedBox(height: 18),
              _buildDiagnosisReport(_diagnosis!),
            ],
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildDiagnosisReport(LeafDoctorDiagnosisModel diag) {
    final isDanger = diag.severityLevel == 'high' || diag.severityLevel == 'critical';
    final accent = diag.isHealthy
        ? const Color(0xFF15803D)
        : (isDanger ? const Color(0xFFB91C1C) : const Color(0xFFB45309));
    final tint = diag.isHealthy
        ? const Color(0xFFF0FDF4)
        : (isDanger ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withOpacity(0.35), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  diag.severityLevel.toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${(diag.confidenceScore * 100).round()}% confidence • ${diag.modelUsed}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            diag.diseaseOrPestName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
          if (diag.scientificName != null && diag.scientificName!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              diag.scientificName!,
              style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              diag.summary,
              style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.textPrimary),
            ),
          ),
          if (diag.weatherSprayWarning != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.wb_sunny_outlined, size: 18, color: Color(0xFFB45309)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      diag.weatherSprayWarning!,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (diag.organicRemedies.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Organic / IPM Treatment',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.primaryGreenDark),
            ),
            const SizedBox(height: 6),
            ...diag.organicRemedies.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '• ${r.title} (${r.dosage}) — ${r.applicationMethod}',
                    style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textPrimary),
                  ),
                )),
          ],
          if (diag.chemicalRemedies.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Recommended Dose (If Above Threshold)',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            ...diag.chemicalRemedies.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '• ${r.title} (${r.dosage}) — ${r.applicationMethod}${r.safetyNote != null ? " Note: ${r.safetyNote}" : ""}',
                    style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textPrimary),
                  ),
                )),
          ],
          if (diag.preventiveSteps.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Preventive Care',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            ...diag.preventiveSteps.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '✓ $s',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
