import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/providers/app_state_provider.dart';
import '../../booking/presentation/eticket_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _showActiveOnly = true;

  static const _allSports = [
    'Futsal',
    'Badminton',
    'Mini Soccer',
    'Basket',
    'Padel',
  ];
  static const _allLevels = ['Pemula', 'Menengah', 'Kompetitif'];

  String _getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'SH';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.length >= 2
        ? trimmed.substring(0, 2).toUpperCase()
        : trimmed[0].toUpperCase();
  }

  void _showEditPreferencesSheet(
    BuildContext context,
    UserProfileState user,
  ) {
    final selectedSports = List<String>.from(user.favoriteSports);
    var selectedLevel = _allLevels.contains(user.level) ? user.level : 'Menengah';
    var isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('EDIT PREFERENSI', style: AppTypography.displayMedium),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        icon: const Icon(Icons.close, color: AppColors.textWhite),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Olahraga Favorit', style: AppTypography.bodyMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allSports.map((sport) {
                      final isSelected = selectedSports.contains(sport);
                      return FilterChip(
                        label: Text(sport),
                        selected: isSelected,
                        onSelected: (val) {
                          setModalState(() {
                            if (val) {
                              selectedSports.add(sport);
                            } else if (selectedSports.length > 1) {
                              selectedSports.remove(sport);
                            }
                          });
                        },
                        backgroundColor: AppColors.background,
                        selectedColor: AppColors.primaryRed,
                        checkmarkColor: AppColors.textWhite,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? AppColors.textWhite
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide.none,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Text('Level Permainan', style: AppTypography.bodyMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: _allLevels.map((lvl) {
                      final isSelected = selectedLevel == lvl;
                      return ChoiceChip(
                        label: Text(lvl),
                        selected: isSelected,
                        onSelected: (_) =>
                            setModalState(() => selectedLevel = lvl),
                        backgroundColor: AppColors.background,
                        selectedColor: AppColors.primaryRed,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? AppColors.textWhite
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide.none,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryRed,
                        foregroundColor: AppColors.textWhite,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                              setModalState(() => isSaving = true);
                              await ref
                                  .read(userProfileProvider.notifier)
                                  .updatePreferences(selectedSports, selectedLevel);
                              if (!context.mounted) return;
                              Navigator.pop(sheetCtx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Preferensi olahraga diperbarui!'),
                                ),
                              );
                            },
                      child: isSaving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text('Simpan Perubahan',
                              style: AppTypography.labelButton),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProfileProvider);
    final bookings = ref.watch(bookingListProvider);

    final displayedBookings = bookings.where((b) {
      final st = (b['status'] ?? 'booked').toString();
      return _showActiveOnly ? st == 'booked' : st != 'booked';
    }).toList();

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primaryRed,
        onRefresh: () => ref.read(bookingListProvider.notifier).fetchBookings(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PROFIL PEMAIN', style: AppTypography.displayLarge),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primaryRed,
                      child: Text(
                        _getInitials(user.name),
                        style: AppTypography.displayMedium,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: AppTypography.bodyLarge
                                .copyWith(fontWeight: FontWeight.bold),
                          ),
                          if (user.email.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              user.email,
                              style:
                                  AppTypography.bodyMedium.copyWith(fontSize: 12),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            '${user.favoriteSports.join(', ')} · Level ${user.level}',
                            style: AppTypography.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit Preferensi',
                      onPressed: () => _showEditPreferencesSheet(context, user),
                      icon: const Icon(
                        Icons.edit_rounded,
                        color: AppColors.accentOrange,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('E-TIKET & BOOKING SAYA',
                      style: AppTypography.displayMedium),
                  Text('${displayedBookings.length} Tiket',
                      style: AppTypography.handwrittenNote),
                ],
              ),
              const SizedBox(height: 10),

              // Toggle Aktif vs Riwayat
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Aktif'),
                    selected: _showActiveOnly,
                    onSelected: (_) => setState(() => _showActiveOnly = true),
                    backgroundColor: AppColors.cardSurface,
                    selectedColor: AppColors.primaryRed,
                    labelStyle: const TextStyle(
                        color: AppColors.textWhite, fontWeight: FontWeight.w600),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    side: BorderSide.none,
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Riwayat (Check-In / Batal)'),
                    selected: !_showActiveOnly,
                    onSelected: (_) => setState(() => _showActiveOnly = false),
                    backgroundColor: AppColors.cardSurface,
                    selectedColor: AppColors.primaryRed,
                    labelStyle: const TextStyle(
                        color: AppColors.textWhite, fontWeight: FontWeight.w600),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    side: BorderSide.none,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (displayedBookings.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.confirmation_number_outlined,
                        color: AppColors.accentOrange,
                        size: 36,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _showActiveOnly
                            ? 'Belum ada E-Tiket aktif'
                            : 'Belum ada riwayat tiket',
                        style: AppTypography.bodyLarge
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),

              ...displayedBookings.map((item) {
                final st = (item['status'] ?? 'booked').toString();
                final statusTag = st == 'checked_in'
                    ? 'SELESAI · CHECK-IN'
                    : st == 'cancelled'
                        ? 'DIBATALKAN'
                        : 'Ketuk untuk buka QR Check-In →';

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ETicketScreen(
                          bookingId: item['id']?.toString(),
                          bookingCode: item['bookingCode'] as String,
                          venueName: item['venueName'] as String,
                          courtName: item['courtName'] as String,
                          dateText: item['dateText'] as String,
                          timeSlot: item['timeSlot'] as String,
                          rentedEquipments: List<String>.from(
                              item['rentedEquipments'] as List),
                          totalPaid: item['totalPaid'] as int,
                          status: st,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.lightCard,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: st == 'cancelled'
                                ? Colors.grey.shade700
                                : st == 'checked_in'
                                    ? const Color(0xFF1E40AF)
                                    : AppColors.primaryRed,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.qr_code_2_rounded,
                              color: Colors.white, size: 32),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['venueName'] as String,
                                style: AppTypography.displayMedium.copyWith(
                                  color: AppColors.textDark,
                                  fontSize: 20,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item['dateText']} · ${item['timeSlot']}',
                                style: AppTypography.bodyMedium
                                    .copyWith(color: const Color(0xFF5E2B22)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                statusTag,
                                style: TextStyle(
                                  color: st == 'cancelled'
                                      ? Colors.grey.shade700
                                      : st == 'checked_in'
                                          ? const Color(0xFF1E40AF)
                                          : AppColors.primaryRed,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accentOrange,
                    side: const BorderSide(color: AppColors.accentOrange),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () =>
                      ref.read(userProfileProvider.notifier).logout(),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(
                    'Keluar Akun',
                    style: AppTypography.labelButton
                        .copyWith(color: AppColors.accentOrange),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}