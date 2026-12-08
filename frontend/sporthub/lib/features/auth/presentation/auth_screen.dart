import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/providers/app_state_provider.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _favoriteSport = 'Futsal';
  String _skillLevel = 'Menengah';
  String _selectedRole = 'player'; // 'player' atau 'venue_admin'

  final _sports = ['Futsal', 'Badminton', 'Mini Soccer', 'Basket', 'Padel'];
  final _levels = ['Pemula', 'Menengah', 'Kompetitif'];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final fullname = _nameController.text.trim();

    if (email.isEmpty || password.isEmpty || (!_isLogin && fullname.isEmpty)) {
      _showSnack('Lengkapi semua kolom wajib terlebih dahulu');
      return;
    }

    setState(() => _isLoading = true);

    String? errorMsg;
    if (_isLogin) {
      errorMsg = await ref.read(userProfileProvider.notifier).loginWithEmail(email, password);
    } else {
      errorMsg = await ref.read(userProfileProvider.notifier).registerUser(
            fullname: fullname,
            email: email,
            password: password,
            favoriteSports: [_favoriteSport],
            skillLevel: _skillLevel,
            role: _selectedRole,
          );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (errorMsg != null) {
      _showSnack(errorMsg);
    }
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: AppColors.primaryRed),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryRed,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.sports_soccer, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Text('SPORTHUB', style: AppTypography.displayLarge),
                  ],
                ),
                const SizedBox(height: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    _isLogin
                        ? 'Masuk untuk booking lapangan & gabung komunitas mabar.'
                        : 'Buat akunmu sebagai pemain atau pengelola lapangan.',
                    key: ValueKey(_isLogin),
                    style: AppTypography.bodyMedium,
                  ),
                ),
                const SizedBox(height: 24),
                AnimatedSize(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        if (!_isLogin) ...[
                          // Pilihan Peran Akun
                          Row(
                            children: [
                              _buildRoleChip('player', 'Pemain', Icons.sports_soccer),
                              const SizedBox(width: 10),
                              _buildRoleChip('venue_admin', 'Pengelola Venue', Icons.stadium),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _buildField(
                            _nameController,
                            _selectedRole == 'venue_admin' ? 'Nama Pengelola / GOR' : 'Nama Lengkap',
                            Icons.person_outline,
                          ),
                          const SizedBox(height: 14),
                        ],
                        _buildField(
                          _emailController,
                          'Email',
                          Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: const TextStyle(color: AppColors.textWhite),
                          decoration: InputDecoration(
                            hintText: 'Password',
                            hintStyle: AppTypography.bodyMedium,
                            prefixIcon: const Icon(Icons.lock_outline, color: AppColors.textSecondary),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        if (!_isLogin && _selectedRole == 'player') ...[
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _favoriteSport,
                            dropdownColor: AppColors.cardSurface,
                            style: const TextStyle(color: AppColors.textWhite),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.sports, color: AppColors.accentOrange),
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: _sports
                                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _favoriteSport = val);
                            },
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _skillLevel,
                            dropdownColor: AppColors.cardSurface,
                            style: const TextStyle(color: AppColors.textWhite),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.emoji_events_outlined, color: AppColors.accentOrange),
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: _levels
                                .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _skillLevel = val);
                            },
                          ),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryRed,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                  )
                                : Text(
                                    _isLogin ? 'MASUK SEKARANG' : 'DAFTAR AKUN',
                                    style: AppTypography.labelButton,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => _isLogin = !_isLogin),
                    child: Text(
                      _isLogin
                          ? 'Belum punya akun? Daftar di sini'
                          : 'Sudah punya akun? Masuk di sini',
                      style: const TextStyle(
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
      ),
    );
  }

  Widget _buildRoleChip(String roleValue, String label, IconData icon) {
    final isSelected = _selectedRole == roleValue;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = roleValue),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryRed : AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.primaryRed : Colors.white12,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: isSelected ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String hint,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: AppColors.textWhite),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTypography.bodyMedium,
        prefixIcon: Icon(icon, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}