import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/providers/auth_provider.dart';

class ApVillageSelection {
  final String id;
  final String name;
  final String mandal;
  final String district;
  final String state;
  final double? latitude;
  final double? longitude;
  final String? soilType;
  final List<String> majorCrops;

  const ApVillageSelection({
    required this.id,
    required this.name,
    required this.mandal,
    required this.district,
    this.state = 'Andhra Pradesh',
    this.latitude,
    this.longitude,
    this.soilType,
    this.majorCrops = const [],
  });

  String get displayLabel =>
      name.toLowerCase() == district.toLowerCase() ? '$name (AP)' : '$name, $district';

  factory ApVillageSelection.fromJson(Map<String, dynamic> json) {
    return ApVillageSelection(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Guntur',
      mandal: json['mandal']?.toString() ?? json['name']?.toString() ?? '',
      district: json['district']?.toString() ?? 'Guntur',
      state: json['state']?.toString() ?? 'Andhra Pradesh',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      soilType: json['soil_type']?.toString(),
      majorCrops: (json['major_crops'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

/// All 26 Official Districts of Andhra Pradesh
const List<String> kAndhraPradeshDistricts = [
  'All Districts',
  'Alluri Sitharama Raju',
  'Anakapalli',
  'Anantapur',
  'Annamayya',
  'Bapatla',
  'Chittoor',
  'Dr. B.R. Ambedkar Konaseema',
  'East Godavari',
  'Eluru',
  'Guntur',
  'Kakinada',
  'Krishna',
  'Kurnool',
  'Nandyal',
  'NTR',
  'Palnadu',
  'Parvathipuram Manyam',
  'Prakasam',
  'Sri Potti Sriramulu Nellore',
  'Sri Sathya Sai',
  'Srikakulam',
  'Tirupati',
  'Visakhapatnam',
  'Vizianagaram',
  'West Godavari',
  'YSR Kadapa',
];

Future<ApVillageSelection?> showApVillagePicker(
  BuildContext context, {
  String? initialDistrict,
}) {
  return showModalBottomSheet<ApVillageSelection>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ApVillagePickerSheet(initialDistrict: initialDistrict),
  );
}

class _ApVillagePickerSheet extends ConsumerStatefulWidget {
  final String? initialDistrict;

  const _ApVillagePickerSheet({this.initialDistrict});

  @override
  ConsumerState<_ApVillagePickerSheet> createState() =>
      _ApVillagePickerSheetState();
}

class _ApVillagePickerSheetState extends ConsumerState<_ApVillagePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  late String _selectedDistrict;
  List<ApVillageSelection> _villages = [];
  bool _isLoading = true;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _selectedDistrict =
        (widget.initialDistrict != null &&
                kAndhraPradeshDistricts.contains(widget.initialDistrict))
            ? widget.initialDistrict!
            : 'All Districts';
    _fetchVillages();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchVillages() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final api = ref.read(apiClientProvider);
    final q = _searchController.text.trim();
    final dist = _selectedDistrict == 'All Districts' ? null : _selectedDistrict;

    try {
      final resp = await api.dio.get(
        '/villages',
        queryParameters: {
          if (q.isNotEmpty) 'q': q,
          if (dist != null) 'district': dist,
          'limit': 80,
        },
      );
      if (resp.statusCode == 200 && resp.data['data'] is List) {
        final parsed = (resp.data['data'] as List<dynamic>)
            .map((e) => ApVillageSelection.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (mounted) {
          setState(() {
            _villages = parsed;
            _isLoading = false;
          });
        }
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _villages = _offlineSeedFallback(q, dist);
        _isLoading = false;
      });
    }
  }

  List<ApVillageSelection> _offlineSeedFallback(String q, String? dist) {
    const seeds = [
      ApVillageSelection(id: 'ap_guntur', name: 'Guntur', mandal: 'Guntur', district: 'Guntur', latitude: 16.3067, longitude: 80.4365, majorCrops: ['Chilli', 'Cotton', 'Paddy']),
      ApVillageSelection(id: 'ap_tenali', name: 'Tenali', mandal: 'Tenali', district: 'Guntur', latitude: 16.2428, longitude: 80.6400, majorCrops: ['Paddy', 'Black Gram']),
      ApVillageSelection(id: 'ap_vijayawada', name: 'Vijayawada', mandal: 'Vijayawada', district: 'NTR', latitude: 16.5062, longitude: 80.6480, majorCrops: ['Paddy', 'Cotton', 'Mango']),
      ApVillageSelection(id: 'ap_vizag', name: 'Visakhapatnam', mandal: 'Visakhapatnam', district: 'Visakhapatnam', latitude: 17.6868, longitude: 83.2185, majorCrops: ['Paddy', 'Coconut']),
      ApVillageSelection(id: 'ap_tirupati', name: 'Tirupati', mandal: 'Tirupati', district: 'Tirupati', latitude: 13.6288, longitude: 79.4192, majorCrops: ['Paddy', 'Groundnut', 'Mango']),
      ApVillageSelection(id: 'ap_anantapur', name: 'Anantapur', mandal: 'Anantapur', district: 'Anantapur', latitude: 14.6819, longitude: 77.6006, majorCrops: ['Groundnut', 'Banana']),
      ApVillageSelection(id: 'ap_kurnool', name: 'Kurnool', mandal: 'Kurnool', district: 'Kurnool', latitude: 15.8281, longitude: 78.0373, majorCrops: ['Cotton', 'Onion']),
      ApVillageSelection(id: 'ap_rajahmundry', name: 'Rajamahendravaram', mandal: 'Rajahmundry', district: 'East Godavari', latitude: 17.0005, longitude: 81.8040, majorCrops: ['Paddy', 'Sugarcane']),
      ApVillageSelection(id: 'ap_bhimavaram', name: 'Bhimavaram', mandal: 'Bhimavaram', district: 'West Godavari', latitude: 16.5449, longitude: 81.5212, majorCrops: ['Paddy', 'Aquaculture']),
      ApVillageSelection(id: 'ap_nellore', name: 'Nellore', mandal: 'Nellore', district: 'Sri Potti Sriramulu Nellore', latitude: 14.4426, longitude: 79.9865, majorCrops: ['Paddy', 'Acid Lime']),
      ApVillageSelection(id: 'ap_kadapa', name: 'Kadapa', mandal: 'Kadapa', district: 'YSR Kadapa', latitude: 14.4673, longitude: 78.8242, majorCrops: ['Banana', 'Turmeric']),
      ApVillageSelection(id: 'ap_kakinada', name: 'Kakinada', mandal: 'Kakinada', district: 'Kakinada', latitude: 16.9891, longitude: 82.2475, majorCrops: ['Paddy', 'Coconut']),
    ];
    final ql = q.toLowerCase();
    return seeds.where((s) {
      if (dist != null && s.district.toLowerCase() != dist.toLowerCase()) return false;
      if (ql.isEmpty) return true;
      return s.name.toLowerCase().contains(ql) || s.district.toLowerCase().contains(ql);
    }).toList();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _fetchVillages);
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.86;
    final typedQuery = _searchController.text.trim();

    return Container(
      height: maxH,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Andhra Pradesh Village',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'All 26 AP districts & live search across every village/mandal',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // District Dropdown + Search Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  value: _selectedDistrict,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Andhra Pradesh District (26 Districts)',
                    prefixIcon: const Icon(Icons.map_outlined, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: kAndhraPradeshDistricts
                      .map((d) => DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedDistrict = val);
                      _fetchVillages();
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Type ANY AP village, mandal, or pincode (e.g. Tenali, Madanapalle)...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: typedQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              _fetchVillages();
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 16),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primaryGreen),
                  )
                : _villages.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.location_searching_rounded, size: 40, color: AppColors.textMuted),
                            const SizedBox(height: 10),
                            Text(
                              typedQuery.isNotEmpty
                                  ? 'No exact match for "$typedQuery" in $_selectedDistrict.'
                                  : 'No villages found.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.textSecondary),
                            ),
                            if (typedQuery.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryGreen,
                                  foregroundColor: Colors.white,
                                ),
                                icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                                label: Text(
                                  'Use "$typedQuery" (${_selectedDistrict == "All Districts" ? "Andhra Pradesh" : _selectedDistrict})',
                                ),
                                onPressed: () {
                                  final dist = _selectedDistrict == 'All Districts'
                                      ? 'Guntur'
                                      : _selectedDistrict;
                                  Navigator.of(context).pop(
                                    ApVillageSelection(
                                      id: 'custom_${typedQuery.toLowerCase().replaceAll(" ", "_")}',
                                      name: typedQuery,
                                      mandal: typedQuery,
                                      district: dist,
                                      state: 'Andhra Pradesh',
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: _villages.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        itemBuilder: (context, index) {
                          final v = _villages[index];
                          final crops = v.majorCrops.take(3).join(', ');
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE9F6EE),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: AppColors.primaryGreen,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              v.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              '${v.mandal} Mandal • ${v.district} District${crops.isNotEmpty ? " • $crops" : ""}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                            onTap: () => Navigator.of(context).pop(v),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
