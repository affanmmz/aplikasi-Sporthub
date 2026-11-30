import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/providers/app_state_provider.dart';

class CreateChallengeScreen extends ConsumerStatefulWidget {
  const CreateChallengeScreen({super.key});

  @override
  ConsumerState<CreateChallengeScreen> createState() =>
      _CreateChallengeScreenState();
}

class _CreateChallengeScreenState extends ConsumerState<CreateChallengeScreen> {
  final _titleController = TextEditingController();
  final _scheduleController = TextEditingController();
  final _venueController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isOpponent = true;
  String _selectedSport = 'Futsal';
  String _selectedLevel = 'Menengah';
  int _maxPlayers = 4;
  bool _isSubmitting = false;

  final _sports = ['Futsal', 'Badminton', 'Mini Soccer', 'Basket', 'Padel'];
  final _levels = ['Pemula', 'Menengah', 'Kompetitif'];
  final _quotas = [2, 4, 6, 8, 10, 12];

  @override
  void dispose() {
    _titleController.dispose();
    _scheduleController.dispose();
    _venueController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textWhite,
        title: Text('BUAT TANTANGAN', style: AppTypography.displayMedium),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tipe Posting', style: AppTypography.bodyMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Cari Lawan (Sparring)')),
                    selected: _isOpponent,
                    onSelected: (_) => setState(() => _isOpponent = true),
                    backgroundColor: AppColors.cardSurface,
                    selectedColor: AppColors.primaryRed,
                    labelStyle: const TextStyle(
                        color: AppColors.textWhite, fontWeight: FontWeight.w600),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    side: BorderSide.none,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Cari Rekan Main')),
                    selected: !_isOpponent,
                    onSelected: (_) => setState(() => _isOpponent = false),
                    backgroundColor: AppColors.cardSurface,
                    selectedColor: AppColors.primaryRed,
                    labelStyle: const TextStyle(
                        color: AppColors.textWhite, fontWeight: FontWeight.w600),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    side: BorderSide.none,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Text(_isOpponent ? 'Nama Tim Kamu' : 'Judul Ajakan Mabar',
                style: AppTypography.bodyMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              style: const TextStyle(color: AppColors.textWhite),
              decoration: _inputDecoration(
                _isOpponent
                    ? 'Contoh: Garuda Futsal FC'
                    : 'Contoh: Mabar Badminton Ganda Santai',
              ),
            ),
            const SizedBox(height: 20),

            if (!_isOpponent) ...[
              Text('Total Kuota Pemain (Termasuk Kamu)',
                  style: AppTypography.bodyMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _quotas.map((q) {
                  final isSelected = _maxPlayers == q;
                  return ChoiceChip(
                    label: Text('$q Orang'),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _maxPlayers = q),
                    backgroundColor: AppColors.cardSurface,
                    selectedColor: AppColors.primaryRed,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppColors.textWhite
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    side: BorderSide.none,
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],

            Text('Cabang Olahraga', style: AppTypography.bodyMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _sports.map((sport) {
                final isSelected = _selectedSport == sport;
                return ChoiceChip(
                  label: Text(sport),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedSport = sport),
                  backgroundColor: AppColors.cardSurface,
                  selectedColor: AppColors.primaryRed,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.textWhite
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  side: BorderSide.none,
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            Text('Level Permainan', style: AppTypography.bodyMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _levels.map((lvl) {
                final isSelected = _selectedLevel == lvl;
                return ChoiceChip(
                  label: Text(lvl),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedLevel = lvl),
                  backgroundColor: AppColors.cardSurface,
                  selectedColor: AppColors.primaryRed,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.textWhite
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  side: BorderSide.none,
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            Text('Jadwal Main', style: AppTypography.bodyMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _scheduleController,
              style: const TextStyle(color: AppColors.textWhite),
              decoration: _inputDecoration('Contoh: JUMAT, 27 NOV · 20:00 WIB'),
            ),
            const SizedBox(height: 20),

            Text('Lokasi Lapangan', style: AppTypography.bodyMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _venueController,
              style: const TextStyle(color: AppColors.textWhite),
              decoration: _inputDecoration('Contoh: Arena Sport Center'),
            ),
            const SizedBox(height: 20),

            Text('Catatan Tambahan (Opsional)', style: AppTypography.bodyMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              style: const TextStyle(color: AppColors.textWhite),
              decoration:
                  _inputDecoration('Contoh: Patungan lapangan di lokasi'),
            ),
            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryRed,
                  foregroundColor: AppColors.textWhite,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _isSubmitting
                    ? null
                    : () async {
                        setState(() => _isSubmitting = true);

                        await ref
                            .read(challengeListProvider.notifier)
                            .addChallenge({
                          'userId': user.id,
                          'creatorName': user.name,
                          'isOpponent': _isOpponent,
                          'maxPlayers': _isOpponent ? 2 : _maxPlayers,
                          'schedule': _scheduleController.text.isEmpty
                              ? 'JUMAT, 27 NOV · 20:00 WIB'
                              : _scheduleController.text.toUpperCase(),
                          'title': _titleController.text.isEmpty
                              ? (_isOpponent
                                  ? '${user.name} FC'
                                  : 'Mabar $_selectedSport')
                              : _titleController.text,
                          'sport': _selectedSport,
                          'venue': _venueController.text.isEmpty
                              ? 'Arena Sport Center'
                              : _venueController.text,
                          'level': _selectedLevel,
                          'note': _noteController.text.isEmpty
                              ? 'Patungan lapangan di lokasi'
                              : _noteController.text,
                        });

                        if (!context.mounted) return;
                        setState(() => _isSubmitting = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Postingan berhasil diterbitkan ke Papan Tantangan!')),
                        );
                        Navigator.pop(context);
                      },
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text('Posting Sekarang', style: AppTypography.labelButton),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.bodyMedium,
      filled: true,
      fillColor: AppColors.cardSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    );
  }
}