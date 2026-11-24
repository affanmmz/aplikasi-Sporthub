import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/app_state_provider.dart';
import 'community_chat_screen.dart';
import 'create_community_screen.dart';

class CommunityRadarScreen extends ConsumerStatefulWidget {
  const CommunityRadarScreen({super.key});

  @override
  ConsumerState<CommunityRadarScreen> createState() => _CommunityRadarScreenState();
}

class _CommunityRadarScreenState extends ConsumerState<CommunityRadarScreen> {
  String _selectedSport = 'Semua';
  final Set<String> _joinedIds = {};
  String? _joiningId;
  final MapController _mapController = MapController();

  final _sports = ['Semua', 'Futsal', 'Badminton', 'Mini Soccer', 'Basket'];

  Future<void> _joinAndOpenChat(DataMap community) async {
    final id = community['id']?.toString() ?? '';
    if (id.isEmpty) return;

    final user = ref.read(userProfileProvider);
    setState(() => _joiningId = id);
    DataMap targetCommunity = community;

    try {
      final res = await ApiClient.dio.post('/communities/$id/join', data: {
        'userId': user.id,
        'userName': user.name,
      });
      if (res.data['data'] != null) {
        targetCommunity = {
          ...community,
          ...Map<String, dynamic>.from(res.data['data'] as Map),
        };
      }
      await ref.read(communityListProvider.notifier).fetchCommunities();
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _joinedIds.add(id);
      _joiningId = null;
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CommunityChatScreen(community: targetCommunity),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userLoc = ref.watch(locationProvider);
    final nearbyCommunities = ref.watch(nearbyCommunitiesProvider);

    final filtered = _selectedSport == 'Semua'
        ? nearbyCommunities
        : nearbyCommunities.where((c) => (c['sport']?.toString() ?? '') == _selectedSport).toList();

    final userLatLng = LatLng(userLoc.latitude, userLoc.longitude);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'PETA KOMUNITAS',
                    style: AppTypography.displayLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryRed,
                    foregroundColor: AppColors.textWhite,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    minimumSize: const Size(44, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CreateCommunityScreen()),
                    );
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Buat'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${filtered.length} komunitas aktif di sekitar ${userLoc.cityName}',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: 14),

            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _sports.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final sport = _sports[index];
                  final isSelected = _selectedSport == sport;
                  return ChoiceChip(
                    label: Text(sport),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedSport = sport),
                    backgroundColor: AppColors.cardSurface,
                    selectedColor: AppColors.primaryRed,
                    labelStyle: TextStyle(
                      color: isSelected ? AppColors.textWhite : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: BorderSide.none,
                  );
                },
              ),
            ),
            const SizedBox(height: 18),

            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 260,
                width: double.infinity,
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: userLatLng,
                        initialZoom: 14.0,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.sporthub.app',
                        ),
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: userLatLng,
                              radius: 3000,
                              useRadiusInMeter: true,
                              color: AppColors.primaryRed.withValues(alpha: 0.12),
                              borderColor: AppColors.primaryRed.withValues(alpha: 0.5),
                              borderStrokeWidth: 1.5,
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: userLatLng,
                              width: 40,
                              height: 40,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.blueAccent,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 3),
                                  boxShadow: const [
                                    BoxShadow(color: Colors.black38, blurRadius: 6),
                                  ],
                                ),
                                child: const Icon(Icons.my_location, color: Colors.white, size: 18),
                              ),
                            ),
                            ...filtered.map((com) {
                              final lat = (com['lat'] as num?)?.toDouble() ?? userLoc.latitude;
                              final lng = (com['lng'] as num?)?.toDouble() ?? userLoc.longitude;
                              final comName = com['name']?.toString() ?? 'Komunitas';
                              return Marker(
                                point: LatLng(lat, lng),
                                width: 140,
                                height: 48,
                                child: GestureDetector(
                                  onTap: () => _joinAndOpenChat(com),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryRed,
                                          borderRadius: BorderRadius.circular(10),
                                          boxShadow: const [
                                            BoxShadow(color: Colors.black45, blurRadius: 4),
                                          ],
                                        ),
                                        child: Text(
                                          comName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.location_on,
                                        color: AppColors.primaryRed,
                                        size: 22,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: FloatingActionButton.small(
                        heroTag: 'recenter_map',
                        backgroundColor: AppColors.cardSurface,
                        foregroundColor: AppColors.textWhite,
                        onPressed: () => _mapController.move(userLatLng, 14.5),
                        child: const Icon(Icons.gps_fixed, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text('KOMUNITAS TERDEKAT', style: AppTypography.displayMedium),
            const SizedBox(height: 12),

            if (filtered.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Belum ada komunitas $_selectedSport di radius 3 km.\nKlik "+ Buat" di atas untuk bikin komunitas baru!',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium,
                ),
              )
            else
              ...filtered.map((com) {
                final id = com['id']?.toString() ?? '';
                final name = com['name']?.toString() ?? 'Komunitas';
                final sport = com['sport']?.toString() ?? 'Olahraga';
                final schedule = com['schedule']?.toString() ?? 'Jadwal fleksibel';
                final members = com['members'] ?? 1;
                final distance = com['distanceKm'] ?? 0.0;
                final isJoined = _joinedIds.contains(id);
                final isLoadingThis = _joiningId == id;

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3ECE7),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              name.toUpperCase(),
                              style: AppTypography.displayMedium.copyWith(color: const Color(0xFF1F0A07)),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryRed,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$distance km',
                              style: const TextStyle(
                                color: AppColors.textWhite,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$sport · $schedule · $members Anggota',
                        style: const TextStyle(color: Color(0xFF5D4037), fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isJoined ? const Color(0xFF2E7D32) : AppColors.primaryRed,
                            foregroundColor: AppColors.textWhite,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: isLoadingThis ? null : () => _joinAndOpenChat(com),
                          icon: isLoadingThis
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                          label: Text(
                            isJoined ? 'Buka Grup Chat' : 'Gabung & Masuk Grup Chat',
                            style: AppTypography.labelButton,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}