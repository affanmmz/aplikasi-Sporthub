import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/providers/app_state_provider.dart';
import '../../../core/utils/app_transitions.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin({String? phone, String? email}) async {
    setState(() => _isLoading = true);
    await ref.read(userProfileProvider.notifier).loginUser(
          phone: phone,
          email: email,
        );
    if (mounted) {
      setState(() => _isLoading = false);
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              Text('MASUK KE SPORTHUB', style: AppTypography.displayLarge),
              const SizedBox(height: 8),
              Text(
                'Booking lapangan, sewa alat, dan temukan lawan tanding di sekitarmu.',
                style: AppTypography.bodyMedium,
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: AppColors.textWhite),
                decoration: InputDecoration(
                  prefixText: '+62 ',
                  prefixStyle: const TextStyle(color: AppColors.accentOrange, fontWeight: FontWeight.bold),
                  hintText: '812 3456 7890',
                  hintStyle: AppTypography.bodyMedium,
                  filled: true,
                  fillColor: AppColors.cardSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryRed,
                    foregroundColor: AppColors.textWhite,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  onPressed: _isLoading
                      ? null
                      : () {
                          final raw = _phoneController.text.trim();
                          final phone = raw.isEmpty ? '+6281234567890' : '+62$raw';
                          _handleLogin(phone: phone);
                        },
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text('Masuk dengan Nomor HP', style: AppTypography.labelButton),
                ),
              ),
              const SizedBox(height: 20),
              Center(child: Text('atau', style: AppTypography.bodyMedium)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textWhite,
                    side: const BorderSide(color: AppColors.cardSurface, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  onPressed: _isLoading
                      ? null
                      : () => _handleLogin(email: 'raka.sporthub@gmail.com'),
                  icon: const Icon(Icons.g_mobiledata, size: 28, color: AppColors.accentOrange),
                  label: Text('Lanjutkan dengan Google', style: AppTypography.labelButton),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => Navigator.of(context).push(
                            AppTransitions.slideFadeRoute(const ForgotPasswordScreen()),
                          ),
                  child: const Text(
                    'Lupa Password?',
                    style: TextStyle(
                      color: AppColors.accentOrange,
                      fontWeight: FontWeight.w600,
                    ),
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