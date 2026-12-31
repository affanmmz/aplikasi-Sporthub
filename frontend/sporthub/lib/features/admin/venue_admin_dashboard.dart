// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:math' as math;
import 'dart:ui_web' as ui_web;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/app_state_provider.dart';
import '../../core/utils/app_transitions.dart';

typedef GeoResult = Map<String, dynamic>;

class VenueAdminDashboard extends ConsumerStatefulWidget {
  const VenueAdminDashboard({super.key});

  @override
  ConsumerState<VenueAdminDashboard> createState() =>
      _VenueAdminDashboardState();
}

class _VenueAdminDashboardState extends ConsumerState<VenueAdminDashboard> {
  final _codeController = TextEditingController();
  List<dynamic> _myVenues = [];
  List<dynamic> _bookings = [];
  List<double> _weeklySeries = [0, 0, 0, 0, 0, 0, 0];
  List<dynamic> _dailyBars = [];
  int _totalRevenue = 0;
  bool _loading = true;
  int _selectedTab = 0;
  String _selectedPeriod = 'Weekly';

  String _formatRupiah(int amount, {bool compact = false}) {
    if (compact) {
      if (amount >= 1000000) {
        return 'Rp ${(amount / 1000000).toStringAsFixed(1)}Jt';
      }
      if (amount >= 1000) {
        return 'Rp ${(amount / 1000).toStringAsFixed(0)}K';
      }
    }
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  @override
  void initState() {
    super.initState();
    _loadAdminData();
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    final user = ref.read(userProfileProvider);
    setState(() => _loading = true);
    try {
      final res = await ApiClient.dio.get(
        '/admin/bookings',
        queryParameters: {
          'ownerId': user.id ?? '',
          'period': _selectedPeriod,
        },
      );
      final rawSeries = (res.data['weeklySeries'] as List?) ?? [];
      setState(() {
        _myVenues = (res.data['venues'] as List?) ?? [];
        _bookings = (res.data['bookings'] as List?) ?? [];
        _totalRevenue = (res.data['totalRevenue'] as num?)?.toInt() ?? 0;
        _weeklySeries = rawSeries.length == 7
            ? rawSeries.map((e) => (e as num).toDouble()).toList()
            : [0, 0, 0, 0, 0, 0, 0];
        _dailyBars = (res.data['dailyBars'] as List?) ?? [];
      });
      ref.read(rawVenuesProvider.notifier).fetchVenues();
    } catch (e) {
      debugPrint('LOAD ADMIN ERROR: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _verifyTicket() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;
    try {
      final res = await ApiClient.dio.post(
        '/admin/checkin-code',
        data: {'bookingCode': code},
      );
      if (!mounted) return;
      _codeController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.data['message']?.toString() ?? 'Check-In Berhasil!'),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _loadAdminData();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Kode tiket tidak valid, dibatalkan, atau sudah dipakai'),
          backgroundColor: AppColors.primaryRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<GeoResult?> _reverseGeocode(double lat, double lng) async {
    try {
      final dio = Dio();
      final res = await dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': lat,
          'lon': lng,
          'accept-language': 'id',
        },
      );
      final data = res.data as GeoResult;
      final addr = (data['address'] as Map?) ?? {};
      final city = (addr['city'] ??
              addr['town'] ??
              addr['county'] ??
              addr['municipality'] ??
              addr['state_district'] ??
              'Surabaya')
          .toString()
          .replaceFirst('Kota ', '')
          .replaceFirst('Kabupaten ', '');
      final displayName = (data['display_name'] ?? '').toString();
      return {
        'city': city,
        'address': displayName,
        'lat': lat,
        'lng': lng,
      };
    } catch (_) {
      return null;
    }
  }

  Future<GeoResult?> _forwardGeocode(String query) async {
    try {
      final dio = Dio();
      final res = await dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'format': 'jsonv2',
          'q': query,
          'limit': 1,
          'addressdetails': 1,
          'accept-language': 'id',
        },
      );
      final list = res.data as List;
      if (list.isEmpty) return null;
      final first = list.first as GeoResult;
      final lat = double.tryParse(first['lat'].toString()) ?? -7.3298;
      final lng = double.tryParse(first['lon'].toString()) ?? 112.7312;
      final addr = (first['address'] as Map?) ?? {};
      final city = (addr['city'] ??
              addr['town'] ??
              addr['county'] ??
              addr['municipality'] ??
              'Surabaya')
          .toString()
          .replaceFirst('Kota ', '')
          .replaceFirst('Kabupaten ', '');
      return {
        'city': city,
        'address': (first['display_name'] ?? query).toString(),
        'lat': lat,
        'lng': lng,
      };
    } catch (_) {
      return null;
    }
  }

  void _showAddVenueDialog() {
    final loc = ref.read(locationProvider);
    final nameCtrl = TextEditingController();
    final searchLocCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'Surabaya');
    final addressCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '120000');

    String sport = 'Futsal';
    bool isSaving = false;
    bool isLocating = false;
    double selectedLat = loc.latitude != 0.0 ? loc.latitude : -7.3298;
    double selectedLng = loc.longitude != 0.0 ? loc.longitude : 112.7312;
    int mapVersion = 0;

    String registerMapPreview(double lat, double lng, int version) {
      final viewType =
          'admin-map-preview-$version-${DateTime.now().millisecondsSinceEpoch}';
      if (kIsWeb) {
        final embedUrl =
            'https://maps.google.com/maps?q=$lat,$lng&z=16&output=embed';
        ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
          return html.IFrameElement()
            ..src = embedUrl
            ..style.border = 'none'
            ..style.width = '100%'
            ..style.height = '100%';
        });
      }
      return viewType;
    }

    String currentMapView =
        registerMapPreview(selectedLat, selectedLng, mapVersion);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> detectCurrentGps() async {
            setDialogState(() => isLocating = true);
            try {
              if (kIsWeb) {
                final pos = await html.window.navigator.geolocation
                    .getCurrentPosition(enableHighAccuracy: true);
                final lat = pos.coords?.latitude?.toDouble();
                final lng = pos.coords?.longitude?.toDouble();
                if (lat != null && lng != null) {
                  final geo = await _reverseGeocode(lat, lng);
                  setDialogState(() {
                    selectedLat = lat;
                    selectedLng = lng;
                    if (geo != null) {
                      cityCtrl.text = geo['city'].toString();
                      addressCtrl.text = geo['address'].toString();
                    }
                    mapVersion++;
                    currentMapView =
                        registerMapPreview(selectedLat, selectedLng, mapVersion);
                  });
                }
              }
            } catch (_) {
              final geo = await _reverseGeocode(selectedLat, selectedLng);
              if (geo != null) {
                setDialogState(() {
                  cityCtrl.text = geo['city'].toString();
                  addressCtrl.text = geo['address'].toString();
                });
              }
            } finally {
              setDialogState(() => isLocating = false);
            }
          }

          Future<void> searchLocationByText() async {
            final q = searchLocCtrl.text.trim().isNotEmpty
                ? searchLocCtrl.text.trim()
                : '${nameCtrl.text.trim()} ${cityCtrl.text.trim()}'.trim();
            if (q.isEmpty) return;

            setDialogState(() => isLocating = true);
            final geo = await _forwardGeocode(q);
            setDialogState(() {
              isLocating = false;
              if (geo != null) {
                selectedLat = geo['lat'] as double;
                selectedLng = geo['lng'] as double;
                cityCtrl.text = geo['city'].toString();
                addressCtrl.text = geo['address'].toString();
                mapVersion++;
                currentMapView =
                    registerMapPreview(selectedLat, selectedLng, mapVersion);
              }
            });
          }

          return AlertDialog(
            backgroundColor: AppColors.cardSurface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Row(
              children: [
                Icon(Icons.add_business_rounded, color: AppColors.primaryRed),
                SizedBox(width: 10),
                Text('Tambah Lapangan',
                    style: TextStyle(color: AppColors.textWhite, fontSize: 18)),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDialogField(
                        nameCtrl, 'Nama GOR / Venue', Icons.stadium_outlined),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: sport,
                      dropdownColor: AppColors.cardSurface,
                      style: const TextStyle(color: AppColors.textWhite),
                      items: [
                        'Futsal',
                        'Badminton',
                        'Mini Soccer',
                        'Basket',
                        'Padel'
                      ]
                          .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) => sport = v ?? 'Futsal',
                      decoration: InputDecoration(
                        labelText: 'Cabang Olahraga',
                        labelStyle:
                            const TextStyle(color: AppColors.textSecondary),
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Tentukan Wilayah / Titik Lokasi',
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: searchLocCtrl,
                            onSubmitted: (_) => searchLocationByText(),
                            style: const TextStyle(
                                color: AppColors.textWhite, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Cari nama jalan / kecamatan...',
                              hintStyle: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 12),
                              prefixIcon: const Icon(Icons.search_rounded,
                                  color: AppColors.textSecondary, size: 18),
                              filled: true,
                              fillColor: AppColors.background,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Cari Alamat',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primaryRed,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: isLocating ? null : searchLocationByText,
                          icon: const Icon(Icons.travel_explore_rounded,
                              color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Gunakan GPS Saat Ini',
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: isLocating ? null : detectCurrentGps,
                          icon: isLocating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.my_location_rounded,
                                  color: Colors.white, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 135,
                        width: double.infinity,
                        child: kIsWeb
                            ? HtmlElementView(
                                key: ValueKey(currentMapView),
                                viewType: currentMapView,
                              )
                            : Container(
                                color: AppColors.background,
                                alignment: Alignment.center,
                                child: Text(
                                  'Lat: ${selectedLat.toStringAsFixed(4)}, Lng: ${selectedLng.toStringAsFixed(4)}',
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Koordinat: ${selectedLat.toStringAsFixed(5)}, ${selectedLng.toStringAsFixed(5)}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 10),
                    ),
                    const SizedBox(height: 10),
                    _buildDialogField(cityCtrl, 'Kota (Terisi Otomatis)',
                        Icons.location_city_outlined),
                    const SizedBox(height: 10),
                    _buildDialogField(addressCtrl,
                        'Alamat Lengkap (Terisi Otomatis)', Icons.map_outlined,
                        maxLines: 2),
                    const SizedBox(height: 10),
                    _buildDialogField(
                      priceCtrl,
                      'Harga Sewa / Jam (Rp)',
                      Icons.payments_outlined,
                      isNumber: true,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryRed,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        if (nameCtrl.text.trim().isEmpty) return;
                        setDialogState(() => isSaving = true);
                        try {
                          final user = ref.read(userProfileProvider);
                          await ApiClient.dio.post('/admin/venues', data: {
                            'ownerId': user.id,
                            'name': nameCtrl.text.trim(),
                            'sport': sport,
                            'city': cityCtrl.text.trim(),
                            'address': addressCtrl.text.trim().isEmpty
                                ? '-'
                                : addressCtrl.text.trim(),
                            'price':
                                int.tryParse(priceCtrl.text.trim()) ?? 100000,
                            'lat': selectedLat,
                            'lng': selectedLng,
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Lapangan berhasil ditambahkan!'),
                                backgroundColor: Color(0xFF16A34A),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                          await _loadAdminData();
                        } catch (e) {
                          setDialogState(() => isSaving = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Gagal simpan venue: $e'),
                                backgroundColor: AppColors.primaryRed,
                              ),
                            );
                          }
                        }
                      },
                child: Text(
                  isSaving ? 'Menyimpan...' : 'Simpan Venue',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDialogField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: AppColors.textWhite, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProfileProvider);
    final checkedInCount =
        _bookings.where((b) => b['status'] == 'checked_in').length;
    final activeBookingsCount =
        _bookings.where((b) => b['status'] != 'cancelled').length;
    final avgBookingValue = activeBookingsCount > 0
        ? (_totalRevenue / activeBookingsCount).round()
        : 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: _selectedTab == 2 || _selectedTab == 0
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primaryRed,
              elevation: 6,
              onPressed: _showAddVenueDialog,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text(
                'Tambah Lapangan',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            )
          : null,
      bottomNavigationBar: _buildBottomNavBar(),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryRed,
          onRefresh: _loadAdminData,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 95),
                children: [
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 40),
                    child: _buildTopHeader(user.name),
                  ),
                  const SizedBox(height: 20),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.03),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey<int>(_selectedTab),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_selectedTab == 0) ...[
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 80),
                              child: _buildKpiGrid(
                                totalVenues: _myVenues.length,
                                totalBookings: _bookings.length,
                                checkedInCount: checkedInCount,
                                totalRevenue: _totalRevenue,
                              ),
                            ),
                            const SizedBox(height: 18),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 140),
                              child: _buildQuickCheckInCard(),
                            ),
                            const SizedBox(height: 18),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 200),
                              child: _buildRevenueTrendCard(avgBookingValue),
                            ),
                            const SizedBox(height: 18),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 260),
                              child: _buildOrderListCard(),
                            ),
                          ] else if (_selectedTab == 1) ...[
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 80),
                              child: _buildBookingsBarChartCard(),
                            ),
                            const SizedBox(height: 18),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 140),
                              child: _buildRevenueTrendCard(avgBookingValue),
                            ),
                            const SizedBox(height: 18),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 200),
                              child: _buildTrendingVenuesCard(),
                            ),
                          ] else if (_selectedTab == 2) ...[
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 80),
                              child: _buildMyVenuesSection(),
                            ),
                          ] else ...[
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 80),
                              child: _buildQuickCheckInCard(),
                            ),
                            const SizedBox(height: 18),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 140),
                              child: _buildOrderListCard(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(String ownerName) {
    final initial = ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'A';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Dashboard',
                style: TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Pengelola · $ownerName',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
        _headerIconBtn(Icons.refresh_rounded, _loadAdminData),
        const SizedBox(width: 8),
        _headerIconBtn(
          Icons.logout_rounded,
          () => ref.read(userProfileProvider.notifier).logout(),
          iconColor: AppColors.primaryRed,
        ),
        const SizedBox(width: 10),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryRed, AppColors.accentOrange],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryRed.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerIconBtn(IconData icon, VoidCallback onTap, {Color? iconColor}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Icon(icon, color: iconColor ?? AppColors.textWhite, size: 20),
      ),
    );
  }

  Widget _buildKpiGrid({
    required int totalVenues,
    required int totalBookings,
    required int checkedInCount,
    required int totalRevenue,
  }) {
    final checkinPct =
        totalBookings > 0 ? ((checkedInCount / totalBookings) * 100).round() : 0;
    final venuePct = math.min(100, totalVenues * 25);
    final bookingPct = math.min(100, totalBookings * 15);
    final revenuePct =
        totalRevenue > 0 ? math.min(100, (totalRevenue / 10000).round()) : 0;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.32,
      children: [
        _buildKpiCard(
          value: '$totalVenues',
          label: 'Total Lapangan',
          percent: venuePct,
          isHighlighted: true,
          barColor: Colors.white,
        ),
        _buildKpiCard(
          value: '$totalBookings',
          label: 'Total Booking',
          percent: bookingPct,
          isHighlighted: false,
          barColor: const Color(0xFF818CF8),
        ),
        _buildKpiCard(
          value: '$checkedInCount',
          label: 'Pemain Check-In',
          percent: checkinPct,
          isHighlighted: false,
          barColor: const Color(0xFF34D399),
        ),
        _buildKpiCard(
          value: _formatRupiah(totalRevenue, compact: true),
          label: 'Pendapatan',
          percent: revenuePct,
          isHighlighted: false,
          barColor: AppColors.primaryRed,
        ),
      ],
    );
  }

  Widget _buildKpiCard({
    required String value,
    required String label,
    required int percent,
    required bool isHighlighted,
    required Color barColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: isHighlighted
            ? const LinearGradient(
                colors: [Color(0xFFDC2626), Color(0xFF7F1D1D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isHighlighted ? null : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isHighlighted
              ? AppColors.primaryRed.withValues(alpha: 0.4)
              : Colors.white.withValues(alpha: 0.06),
        ),
        boxShadow: isHighlighted
            ? [
                BoxShadow(
                  color: AppColors.primaryRed.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                )
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: isHighlighted ? Colors.white70 : AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '0%',
                    style: TextStyle(
                      color:
                          isHighlighted ? Colors.white60 : AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: TextStyle(
                      color: isHighlighted ? Colors.white : AppColors.textWhite,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (percent.clamp(0, 100)) / 100,
                  minHeight: 5,
                  backgroundColor: isHighlighted
                      ? Colors.black.withValues(alpha: 0.28)
                      : AppColors.background,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector() {
    const periods = ['Monthly', 'Weekly', 'Today'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: periods.map((p) {
        final active = _selectedPeriod == p;
        return GestureDetector(
          onTap: () {
            if (_selectedPeriod == p) return;
            setState(() => _selectedPeriod = p);
            _loadAdminData();
          },
          child: Container(
            margin: const EdgeInsets.only(left: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: active ? AppColors.primaryRed : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              p,
              style: TextStyle(
                color: active ? Colors.white : AppColors.textSecondary,
                fontSize: 11,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRevenueTrendCard(int avgBookingValue) {
    final todayIndex = DateTime.now().weekday % 7;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Revenue',
                  style: TextStyle(
                    color: AppColors.textWhite,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildPeriodSelector(),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildMiniStatTile(
                  icon: Icons.bar_chart_rounded,
                  value: _formatRupiah(_totalRevenue, compact: true),
                  label: 'Total Sales',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMiniStatTile(
                  icon: Icons.trending_up_rounded,
                  value: _formatRupiah(avgBookingValue, compact: true),
                  label: 'Avg. Booking',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 130,
            width: double.infinity,
            child: CustomPaint(
              painter: _RevenueLineChartPainter(
                values: _weeklySeries,
                highlightIndex: todayIndex,
                lineColor: AppColors.primaryRed,
                fillColor: AppColors.primaryRed.withValues(alpha: 0.22),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              const labels = ['M', 'S', 'S', 'R', 'K', 'J', 'S'];
              final isToday = i == todayIndex;
              return Text(
                labels[i],
                style: TextStyle(
                  color: isToday ? AppColors.textWhite : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatTile({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primaryRed, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textWhite,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsBarChartCard() {
    final bars = _dailyBars.isNotEmpty
        ? _dailyBars
        : [
            {'label': 'Sen', 'booked': 0, 'checkedIn': 0},
            {'label': 'Sel', 'booked': 0, 'checkedIn': 0},
            {'label': 'Rab', 'booked': 0, 'checkedIn': 0},
            {'label': 'Kam', 'booked': 0, 'checkedIn': 0},
            {'label': 'Jum', 'booked': 0, 'checkedIn': 0},
            {'label': 'Sab', 'booked': 0, 'checkedIn': 0},
            {'label': 'Min', 'booked': 0, 'checkedIn': 0},
          ];

    int maxCount = 1;
    for (final item in bars) {
      final b = (item['booked'] as num?)?.toInt() ?? 0;
      if (b > maxCount) maxCount = b;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Statistik Booking',
                  style: TextStyle(
                    color: AppColors.textWhite,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildPeriodSelector(),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _legendDot(AppColors.primaryRed, 'Total Booking'),
              const SizedBox(width: 14),
              _legendDot(const Color(0xFF34D399), 'Checked-In'),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 145,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(bars.length, (i) {
                final booked = (bars[i]['booked'] as num?)?.toInt() ?? 0;
                final checkedIn = (bars[i]['checkedIn'] as num?)?.toInt() ?? 0;
                final bookedH = booked == 0 ? 6.0 : (booked / maxCount) * 105;
                final checkedH =
                    checkedIn == 0 ? 6.0 : (checkedIn / maxCount) * 105;

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          width: 10,
                          height: bookedH,
                          decoration: BoxDecoration(
                            color: AppColors.primaryRed,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Container(
                          width: 10,
                          height: checkedH,
                          decoration: BoxDecoration(
                            color: const Color(0xFF34D399),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      bars[i]['label'].toString(),
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      ],
    );
  }

  Widget _buildQuickCheckInCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.qr_code_scanner_rounded,
                  color: AppColors.primaryRed, size: 20),
              SizedBox(width: 8),
              Text(
                'Verifikasi Check-In E-Ticket',
                style: TextStyle(
                  color: AppColors.textWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(
                    color: AppColors.textWhite,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Masukkan Kode (mis. SH-8492)',
                    hintStyle: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.normal,
                      letterSpacing: 0,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryRed,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _verifyTicket,
                child: const Text(
                  'Check-In',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrendingVenuesCard() {
    final sortedVenues = [..._myVenues];
    sortedVenues.sort((a, b) {
      final countA = _bookings
          .where((bk) =>
              bk['venue_name'] == a['name'] && bk['status'] != 'cancelled')
          .length;
      final countB = _bookings
          .where((bk) =>
              bk['venue_name'] == b['name'] && bk['status'] != 'cancelled')
          .length;
      return countB.compareTo(countA);
    });

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Lapangan Populer',
                  style: TextStyle(
                    color: AppColors.textWhite,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildPeriodSelector(),
            ],
          ),
          const SizedBox(height: 14),
          if (sortedVenues.isEmpty)
            const Text(
              'Belum ada lapangan terdaftar.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            )
          else
            ...sortedVenues.map((v) {
              final venueBookings = _bookings
                  .where((b) =>
                      b['venue_name'] == v['name'] &&
                      b['status'] != 'cancelled')
                  .length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryRed.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.stadium_rounded,
                          color: AppColors.primaryRed),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v['name'].toString(),
                            style: const TextStyle(
                              color: AppColors.textWhite,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${v['sport']} · ${v['city']}',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$venueBookings',
                          style: const TextStyle(
                            color: AppColors.textWhite,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const Text(
                          'Bookings',
                          style:
                              TextStyle(color: Color(0xFF34D399), fontSize: 11),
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

  Widget _buildMyVenuesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Lapangan Saya (${_myVenues.length})',
              style: const TextStyle(
                color: AppColors.textWhite,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            TextButton.icon(
              onPressed: _showAddVenueDialog,
              icon: const Icon(Icons.add_rounded,
                  color: AppColors.primaryRed, size: 18),
              label: const Text('Tambah',
                  style: TextStyle(color: AppColors.primaryRed)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_myVenues.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Belum ada lapangan terdaftar. Klik tombol + Tambah Lapangan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          ..._myVenues.map((v) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.06)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryRed, AppColors.accentOrange],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.sports_soccer_rounded,
                          color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v['name'].toString(),
                            style: const TextStyle(
                              color: AppColors.textWhite,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${v['sport']} · ${v['city']}',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 12),
                          ),
                          if ((v['address'] ?? '').toString().isNotEmpty &&
                              v['address'] != '-')
                            Text(
                              v['address'].toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 11),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_formatRupiah((v['price'] as num?)?.toInt() ?? 0, compact: true)}/jam',
                        style: const TextStyle(
                          color: AppColors.accentOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
      ],
    );
  }

  Widget _buildOrderListCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Order List',
                  style: TextStyle(
                    color: AppColors.textWhite,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildPeriodSelector(),
            ],
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.primaryRed)),
            )
          else if (_bookings.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada pemesanan pada lapangan Anda.',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            )
          else
            ..._bookings.map((b) {
              final venueName = b['venue_name']?.toString() ?? 'Venue';
              final initials = venueName.length >= 2
                  ? venueName.substring(0, 2).toUpperCase()
                  : venueName.toUpperCase();
              final status = b['status']?.toString() ?? 'booked';
              final isCheckedIn = status == 'checked_in';
              final isCancelled = status == 'cancelled';

              Color badgeBg = AppColors.primaryRed.withValues(alpha: 0.16);
              Color badgeText = AppColors.accentOrange;
              String badgeLabel = 'Booked';

              if (isCheckedIn) {
                badgeBg = const Color(0xFF16A34A).withValues(alpha: 0.2);
                badgeText = const Color(0xFF4ADE80);
                badgeLabel = 'Checked In';
              } else if (isCancelled) {
                badgeBg = Colors.white.withValues(alpha: 0.08);
                badgeText = AppColors.textSecondary;
                badgeLabel = 'Cancelled';
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 21,
                      backgroundColor: AppColors.background,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: AppColors.textWhite,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$venueName (${b['booking_code']})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textWhite,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${b['date_text']} · ${b['time_slot']}',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+ ${_formatRupiah((b['total_paid'] as num?)?.toInt() ?? 0, compact: true)}',
                      style: const TextStyle(
                        color: AppColors.textWhite,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          color: badgeText,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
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

  Widget _buildBottomNavBar() {
    final items = [
      (Icons.grid_view_rounded, 'Dashboard'),
      (Icons.show_chart_rounded, 'Analytics'),
      (Icons.stadium_rounded, 'Lapangan'),
      (Icons.qr_code_scanner_rounded, 'Check-In'),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF140B0B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final active = _selectedTab == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedTab = index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primaryRed.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    items[index].$1,
                    color:
                        active ? AppColors.primaryRed : AppColors.textSecondary,
                    size: 21,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    items[index].$2,
                    style: TextStyle(
                      color:
                          active ? AppColors.textWhite : AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: active ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _RevenueLineChartPainter extends CustomPainter {
  final List<double> values;
  final int highlightIndex;
  final Color lineColor;
  final Color fillColor;

  _RevenueLineChartPainter({
    required this.values,
    required this.highlightIndex,
    required this.lineColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;

    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final points = <Offset>[];
    final stepX = size.width / (values.length - 1);
    for (int i = 0; i < values.length; i++) {
      final x = stepX * i;
      final normalized = values[i].clamp(0.0, 1.0);
      final y = size.height -
          (0.08 * size.height) -
          (normalized * (size.height * 0.84));
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final midX = (points[i].dx + points[i + 1].dx) / 2;
      linePath.cubicTo(
        midX,
        points[i].dy,
        midX,
        points[i + 1].dy,
        points[i + 1].dx,
        points[i + 1].dy,
      );
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [fillColor, fillColor.withValues(alpha: 0.0)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, strokePaint);

    if (highlightIndex >= 0 && highlightIndex < points.length) {
      final p = points[highlightIndex];
      canvas.drawLine(
        Offset(p.dx, p.dy),
        Offset(p.dx, size.height),
        Paint()
          ..color = lineColor.withValues(alpha: 0.35)
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(p, 5.5, Paint()..color = lineColor);
      canvas.drawCircle(p, 2.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _RevenueLineChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.highlightIndex != highlightIndex;
}