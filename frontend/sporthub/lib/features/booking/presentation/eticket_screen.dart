import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/providers/app_state_provider.dart';
import '../../../core/utils/currency_formatter.dart';

class ETicketScreen extends ConsumerStatefulWidget {
  final String? bookingId;
  final String bookingCode;
  final String venueName;
  final String courtName;
  final String dateText;
  final String timeSlot;
  final List<String> rentedEquipments;
  final int totalPaid;
  final String status;

  const ETicketScreen({
    super.key,
    this.bookingId,
    this.bookingCode = 'SH-20261120-8842',
    this.venueName = 'ARENA SPORT CENTER',
    this.courtName = 'Lapangan A · Vinyl Standar FIFA',
    this.dateText = 'Jumat, 20 Nov 2026',
    this.timeSlot = '20:00 - 21:00 WIB (1 Jam)',
    this.rentedEquipments = const ['1x Bola Futsal Match', '1x Rompi Tim (1 Set)'],
    this.totalPaid = 165000,
    this.status = 'booked',
  });

  @override
  ConsumerState<ETicketScreen> createState() => _ETicketScreenState();
}

class _ETicketScreenState extends ConsumerState<ETicketScreen> {
  late String _currentStatus;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.status;
  }

  void _backToHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _handleCheckIn() async {
    if (widget.bookingId == null || _isProcessing) return;
    setState(() => _isProcessing = true);
    final err = await ref
        .read(bookingListProvider.notifier)
        .checkInBooking(widget.bookingId!);
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      if (err == null) _currentStatus = 'checked_in';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Check-In berhasil! Selamat bertanding.'),
      ),
    );
  }

  Future<void> _handleCancel() async {
    if (widget.bookingId == null || _isProcessing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        title: const Text('Batalkan Booking?',
            style: TextStyle(color: AppColors.textWhite)),
        content: const Text(
          'Slot jam lapangan ini akan dibuka kembali untuk pemain lain.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.primaryRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Batalkan',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isProcessing = true);
    final err = await ref
        .read(bookingListProvider.notifier)
        .cancelBooking(widget.bookingId!);
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      if (err == null) _currentStatus = 'cancelled';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Booking berhasil dibatalkan.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCheckedIn = _currentStatus == 'checked_in';
    final isCancelled = _currentStatus == 'cancelled';

    final badgeColor = isCancelled
        ? const Color(0xFF7F1D1D)
        : isCheckedIn
            ? const Color(0xFF1E40AF)
            : const Color(0xFF1B7A3E);

    final badgeLabel = isCancelled
        ? 'DIBATALKAN'
        : isCheckedIn
            ? 'SELESAI · SUDAH CHECK-IN'
            : 'LUNAS · SIAP CHECK-IN';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _backToHome(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textWhite,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => _backToHome(context),
          ),
          title: Text('E-TIKET BOOKING', style: AppTypography.displayMedium),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.lightCard,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badgeLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.venueName,
                      textAlign: TextAlign.center,
                      style: AppTypography.displayMedium.copyWith(
                        color: AppColors.textDark,
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.courtName,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: const Color(0xFF5E2B22),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Opacity(
                      opacity: isCancelled ? 0.35 : 1.0,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primaryRed.withValues(alpha: 0.2),
                            width: 2,
                          ),
                        ),
                        child: QrImageView(
                          data: widget.bookingCode,
                          version: QrVersions.auto,
                          size: 190.0,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: AppColors.textDark,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.bookingCode,
                      style: AppTypography.displayMedium.copyWith(
                        color: AppColors.primaryRed,
                        fontSize: 22,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      isCancelled
                          ? 'Tiket ini telah dibatalkan'
                          : isCheckedIn
                              ? 'Tiket sudah dipindai saat check-in di venue'
                              : 'Tunjukkan QR Code ini ke petugas venue maksimal 15 menit sebelum main',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: const Color(0xFF5E2B22),
                        fontSize: 12,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Divider(color: Color(0xFFD6C2B9), thickness: 1.5),
                    ),
                    _buildDetailRow('Tanggal', widget.dateText),
                    const SizedBox(height: 10),
                    _buildDetailRow('Jam Main', widget.timeSlot),
                    const SizedBox(height: 10),
                    _buildDetailRow(
                      'Perlengkapan',
                      widget.rentedEquipments.isEmpty
                          ? '-'
                          : widget.rentedEquipments.join('\n'),
                    ),
                    const SizedBox(height: 10),
                    _buildDetailRow('Total Bayar', formatRupiah(widget.totalPaid),
                        isBold: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (widget.bookingId != null &&
                  !isCheckedIn &&
                  !isCancelled) ...[
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryRed,
                            side: const BorderSide(color: AppColors.primaryRed),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _isProcessing ? null : _handleCancel,
                          icon: const Icon(Icons.cancel_outlined, size: 18),
                          label: const Text('Batalkan'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1B7A3E),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _isProcessing ? null : _handleCheckIn,
                          icon: const Icon(Icons.qr_code_scanner_rounded,
                              size: 18),
                          label: const Text('Simulasi Check-In'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textWhite,
                    side: const BorderSide(color: AppColors.accentOrange),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => _backToHome(context),
                  icon: const Icon(Icons.home_rounded),
                  label: Text('Kembali ke Halaman Utama',
                      style: AppTypography.labelButton),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style:
              AppTypography.bodyMedium.copyWith(color: const Color(0xFF6E3B31)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.bodyMedium.copyWith(
              color: isBold ? AppColors.primaryRed : AppColors.textDark,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}