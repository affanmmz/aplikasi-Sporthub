import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/network/api_client.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _codeSent = false;
  bool _obscurePassword = true;
  String? _devCodeHint;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  Future<void> _requestResetCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showMessage('Email wajib diisi', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.dio.post('/auth/forgot-password', data: {
        'email': email,
      });
      final data = res.data as Map<String, dynamic>?;
      setState(() {
        _codeSent = true;
        _devCodeHint = data?['devResetCode']?.toString();
      });
      _showMessage(data?['message']?.toString() ?? 'Kode reset telah dibuat');
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Gagal mengirim permintaan reset password';
      _showMessage(msg, isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitNewPassword() async {
    final email = _emailController.text.trim();
    final code = _codeController.text.trim();
    final newPassword = _newPasswordController.text;

    if (code.isEmpty || newPassword.length < 8) {
      _showMessage('Kode reset wajib diisi & password minimal 8 karakter',
          isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.dio.post('/auth/reset-password', data: {
        'email': email,
        'code': code,
        'newPassword': newPassword,
      });
      final data = res.data as Map<String, dynamic>?;
      _showMessage(data?['message']?.toString() ?? 'Password berhasil direset');
      if (mounted) Navigator.of(context).pop();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Gagal mereset password';
      _showMessage(msg, isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String hint, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.bodyMedium,
      filled: true,
      fillColor: AppColors.cardSurface,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textWhite),
        title: Text('Lupa Password', style: AppTypography.labelButton),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _codeSent ? 'MASUKKAN KODE RESET' : 'RESET PASSWORD',
                    style: AppTypography.displayLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _codeSent
                        ? 'Masukkan kode 6 digit dan password baru (minimal 8 karakter).'
                        : 'Masukkan email akunmu untuk mendapatkan kode reset password.',
                    style: AppTypography.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _emailController,
                    enabled: !_codeSent,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: AppColors.textWhite),
                    decoration:
                        _inputDecoration('Email akun (contoh: nama@email.com)'),
                  ),
                  if (_codeSent) ...[
                    if (_devCodeHint != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.accentOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Dev Mode — Kode Reset: $_devCodeHint',
                          style: const TextStyle(
                            color: AppColors.accentOrange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textWhite),
                      decoration: _inputDecoration('Kode Reset 6 Digit'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _newPasswordController,
                      obscureText: _obscurePassword,
                      style: const TextStyle(color: AppColors.textWhite),
                      decoration: _inputDecoration(
                        'Password Baru (min. 8 karakter)',
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryRed,
                        foregroundColor: AppColors.textWhite,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                      ),
                      onPressed: _isLoading
                          ? null
                          : (_codeSent
                              ? _submitNewPassword
                              : _requestResetCode),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              _codeSent
                                  ? 'Simpan Password Baru'
                                  : 'Kirim Kode Reset',
                              style: AppTypography.labelButton,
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
}
