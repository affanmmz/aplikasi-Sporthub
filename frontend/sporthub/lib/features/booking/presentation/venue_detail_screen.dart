import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/app_state_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import 'eticket_screen.dart';

class VenueDetailScreen extends ConsumerStatefulWidget {
  final DataMap venue;

  const VenueDetailScreen({super.key, required this.venue});

  @override
  ConsumerState<VenueDetailScreen> createState() => _VenueDetailScreenState();
}

class _VenueDetailScreenState extends ConsumerState<VenueDetailScreen> {
  final _timeSlots = ['18:00', '19:00', '20:00', '21:00', '22:00'];
  final _selectedSlots = <String>{};
  Set<String> _liveBookedSlots = {};
  late DataMapList _equipments;
  late DateTime _selectedDate;
  late List<DateTime> _quickDates;
  bool _isSubmitting = false;

  static const _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu'
  ];
  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des'
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _quickDates = List.generate(
      7,
      (i) => _selectedDate.add(Duration(days: i)),
    );

    final rawEq = (widget.venue['equipments'] as List?) ?? [];
    _equipments = rawEq.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return {
        'name': (m['name'] ?? 'Perlengkapan').toString(),
        'price': (m['price'] as num?)?.toInt() ?? 0,
        'stock': (m['stock'] as num?)?.toInt() ?? 1,
        'qty': (m['qty'] as num?)?.toInt() ?? 0,
      };
    }).toList();

    _fetchLiveBookedSlots();
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = date.difference(today).inDays;
    final prefix = diff == 0
        ? 'Hari Ini'
        : diff == 1
            ? 'Besok'
            : _dayNames[date.weekday - 1];
    return '$prefix, ${date.day} ${_monthNames[date.month - 1]} ${date.year}';
  }

  String get _venueName => (widget.venue['name'] ?? 'Sport Venue').toString();
  String get _courtName =>
      (widget.venue['courtName'] ?? widget.venue['court_name'] ?? 'Lapangan Utama')
          .toString();
  String get _address => (widget.venue['address'] ?? '').toString();
  String get _hours => (widget.venue['hours'] ?? '08:00 - 23:00 WIB').toString();
  String get _distanceKm => (widget.venue['distanceKm'] ?? '0').toString();
  int get _pricePerHour => (widget.venue['price'] as num?)?.toInt() ?? 0;

  Future<void> _fetchLiveBookedSlots() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isToday = _selectedDate == today;

    final baseBooked = isToday
        ? ((widget.venue['bookedSlots'] ?? widget.venue['booked_slots'] ?? [])
                as List)
            .map((e) => e.toString())
            .toSet()
        : <String>{};

    if (mounted) {
      setState(() {
        _liveBookedSlots = baseBooked;
        _selectedSlots.removeWhere((s) => _liveBookedSlots.contains(s));
      });
    }

    try {
      final response = await ApiClient.dio.get(
        '/bookings',
        queryParameters: {
          'venueName': _venueName.toUpperCase(),
          'dateText': _formatDateLabel(_selectedDate),
        },
      );
      final list = response.data['data'] as List;
      final taken = <String>{...baseBooked};
      for (final b in list) {
        final ts = (b['timeSlot'] ?? '').toString();
        for (final slot in _timeSlots) {
          if (ts.contains(slot)) {
            taken.add(slot);
          }
        }
      }
      if (mounted) {
        setState(() {
          _liveBookedSlots = taken;
          _selectedSlots.removeWhere((s) => _liveBookedSlots.contains(s));
        });
      }
    } catch (_) {}
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primaryRed,
              onPrimary: Colors.white,
              surface: AppColors.cardSurface,
              onSurface: AppColors.textWhite,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
        if (!_quickDates.contains(_selectedDate)) {
          _quickDates = [..._quickDates.take(6), _selectedDate];
        }
      });
      await _fetchLiveBookedSlots();
    }
  }

  int get _totalAmount {
    final courtTotal = _selectedSlots.length * _pricePerHour;
    final eqTotal = _equipments.fold<int>(
      0,
      (sum, item) => sum + ((item['price'] as int) * (item['qty'] as int)),
    );
    return courtTotal + eqTotal;
  }

  @override
  Widget build(BuildContext context) {
    final dateText = _formatDateLabel(_selectedDate);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textWhite,
        title: Text('DETAIL VENUE', style: AppTypography.displayMedium),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_venueName.toUpperCase(), style: AppTypography.displayLarge),
            const SizedBox(height: 4),
            Text(
              '${_address.isNotEmpty ? '$_address · ' : ''}$_distanceKm km · $_hours',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: 24),

            Text('PILIH LAPANGAN', style: AppTypography.displayMedium),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primaryRed, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_courtName, style: AppTypography.bodyLarge),
                        const SizedBox(height: 4),
                        Text('${formatRupiah(_pricePerHour)} / jam',
                            style: AppTypography.bodyMedium),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle, color: AppColors.primaryRed),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Pemilih Tanggal Dinamis
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('PILIH TANGGAL', style: AppTypography.displayMedium),
                TextButton.icon(
                  onPressed: _pickCustomDate,
                  icon: const Icon(Icons.calendar_month_rounded,
                      color: AppColors.accentOrange, size: 18),
                  label: const Text(
                    'Kalender',
                    style: TextStyle(
                      color: AppColors.accentOrange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _quickDates.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final d = _quickDates[index];
                  final isSelected = d == _selectedDate;
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  final diff = d.difference(today).inDays;
                  final dayLabel = diff == 0
                      ? 'Hari Ini'
                      : diff == 1
                          ? 'Besok'
                          : _dayNames[d.weekday - 1].substring(0, 3);

                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedDate = d);
                      _fetchLiveBookedSlots();
                    },
                    child: Container(
                      width: 78,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryRed
                            : AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayLabel,
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${d.day} ${_monthNames[d.month - 1]}',
                            style: const TextStyle(
                              color: AppColors.textWhite,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('PILIH JAM (WIB)', style: AppTypography.displayMedium),
                Text('1 slot = 1 jam', style: AppTypography.handwrittenNote),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _timeSlots.map((slot) {
                final isBooked = _liveBookedSlots.contains(slot);
                final isSelected = _selectedSlots.contains(slot);

                return GestureDetector(
                  onTap: isBooked
                      ? null
                      : () {
                          setState(() {
                            if (isSelected) {
                              _selectedSlots.remove(slot);
                            } else {
                              _selectedSlots.add(slot);
                            }
                          });
                        },
                  child: Container(
                    width: 96,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isBooked
                          ? const Color(0xFF1E0603)
                          : isSelected
                              ? AppColors.primaryRed
                              : AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      isBooked ? '$slot\nPenuh' : slot,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isBooked ? Colors.white38 : AppColors.textWhite,
                        fontWeight: FontWeight.bold,
                        fontSize: isBooked ? 11 : 14,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            if (_equipments.isNotEmpty) ...[
              Text('SEWA PERLENGKAPAN (OPSIONAL)',
                  style: AppTypography.displayMedium),
              const SizedBox(height: 4),
              Text('Tersedia selama jam pemesanan lapangan',
                  style: AppTypography.bodyMedium),
              const SizedBox(height: 12),
              ..._equipments.map((eq) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(eq['name'] as String,
                                style: AppTypography.bodyLarge),
                            Text(
                                '${formatRupiah(eq['price'] as int)} · Stok: ${eq['stock']}',
                                style: AppTypography.bodyMedium),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: (eq['qty'] as int) > 0
                                ? () => setState(
                                    () => eq['qty'] = (eq['qty'] as int) - 1)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline,
                                color: AppColors.textWhite),
                          ),
                          Text('${eq['qty']}', style: AppTypography.bodyLarge),
                          IconButton(
                            onPressed: (eq['qty'] as int) < (eq['stock'] as int)
                                ? () => setState(
                                    () => eq['qty'] = (eq['qty'] as int) + 1)
                                : null,
                            icon: const Icon(Icons.add_circle_outline,
                                color: AppColors.accentOrange),
                          ),
                        ],
                      )
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total (${_selectedSlots.length} jam)',
                      style: AppTypography.bodyMedium),
                  Text(formatRupiah(_totalAmount),
                      style: AppTypography.statNumber),
                ],
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryRed,
                  foregroundColor: AppColors.textWhite,
                  minimumSize: const Size(160, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: (_selectedSlots.isEmpty || _isSubmitting)
                    ? null
                    : () async {
                        setState(() => _isSubmitting = true);

                        final user = ref.read(userProfileProvider);
                        final selectedItems = _equipments
                            .where((e) => (e['qty'] as int) > 0)
                            .map((e) => '${e['qty']}x ${e['name']}')
                            .toList();
                        final sortedSlots = _selectedSlots.toList()..sort();
                        final timeText =
                            '${sortedSlots.join(', ')} WIB (${_selectedSlots.length} Jam)';
                        final fallbackCode =
                            'SH-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

                        try {
                          final savedBooking = await ref
                              .read(bookingListProvider.notifier)
                              .addBooking({
                            'userId': user.id,
                            'venueId': widget.venue['id'],
                            'bookingCode': fallbackCode,
                            'venueName': _venueName.toUpperCase(),
                            'courtName': _courtName,
                            'dateText': dateText,
                            'timeSlot': timeText,
                            'selectedSlots': sortedSlots,
                            'rentedEquipments': selectedItems,
                            'totalPaid': _totalAmount,
                          });

                          await ref
                              .read(rawVenuesProvider.notifier)
                              .fetchVenues();

                          if (!context.mounted) return;
                          setState(() => _isSubmitting = false);

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ETicketScreen(
                                bookingId: savedBooking['id']?.toString(),
                                bookingCode:
                                    (savedBooking['bookingCode'] as String?) ??
                                        fallbackCode,
                                venueName: _venueName.toUpperCase(),
                                courtName: _courtName,
                                dateText:
                                    (savedBooking['dateText'] as String?) ??
                                        dateText,
                                timeSlot: timeText,
                                rentedEquipments: selectedItems,
                                totalPaid: _totalAmount,
                                status:
                                    (savedBooking['status'] as String?) ?? 'booked',
                              ),
                            ),
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          setState(() => _isSubmitting = false);
                          await _fetchLiveBookedSlots();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppColors.primaryRed,
                              content: Text(
                                e.toString().replaceFirst('Exception: ', ''),
                              ),
                            ),
                          );
                        }
                      },
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text('Lanjut Bayar', style: AppTypography.labelButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}