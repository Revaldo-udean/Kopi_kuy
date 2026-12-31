import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/api_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/auth_coordinator.dart';
import '../../core/services/customer_auth_service.dart';
import '../../core/services/session_storage.dart';
import '../../core/services/session_lifecycle.dart';
import '../../core/services/account_state_reset.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../checker/checker_widgets.dart' show checkerTab;
import '../rider/rider_widgets.dart' show riderTab;
import '../../widgets/back_arrow.dart';
import '../../widgets/google_logo.dart';
import '../../widgets/kopi_kuy_logo.dart';
import '../../widgets/sheets.dart';
import '../../models/nav_state.dart';

/// Layar 3: Masuk Akun (tab Riders / Customer).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _api = ApiClient();
  late final CustomerAuthService _customerAuth = CustomerAuthService(_api);
  final _customerStorage = CustomerSessionStorage();
  late final AuthCoordinator _auth = AuthCoordinator(
    auth: AuthService(_api),
    storage: SessionStorage(),
    lifecycle: SessionLifecycle(_api),
  );
  bool _loginLoading = false;

  bool _hidePassword = true;
  bool _isCustomer = true;
  bool _argRead = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Dari layar Aplikasi Petugas: langsung buka tab Petugas.
    if (!_argRead) {
      _argRead = true;
      if (ModalRoute.of(context)?.settings.arguments == 'petugas') {
        _isCustomer = false;
      }
    }
  }

  final _id = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loginLoading) return;

    if (_id.text.trim().isEmpty || _password.text.isEmpty) {
      snack(context, 'Isi email dan kata sandi dulu');
      return;
    }

    if (_isCustomer) {
      setState(() => _loginLoading = true);
      try {
        final result = await _customerAuth.login(
          identifier: _id.text.trim(),
          password: _password.text,
        );
        try {
          final identity = await _customerAuth.me(result.token);

          if (identity.id != result.customer.id) {
            throw const FormatException('Customer identity mismatch');
          }

          await SessionLifecycle(_api).clearPreviousSessions();
          await _customerStorage.saveSession(
            CustomerAuthResult(
              customer: identity,
              token: result.token,
              expiresAt: result.expiresAt,
            ),
          );
          AccountStateReset.hydrateCustomer(identity);
        } catch (_) {
          try {
            await _customerAuth.logout(result.token);
          } catch (_) {
            // Best-effort revocation.
          }
          rethrow;
        }
        if (!mounted) return;
        mainTab.value = 0;
        Navigator.of(context)
            .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
      } on ApiException catch (error) {
        if (!mounted) return;
        snack(
          context,
          error.statusCode == 401
              ? 'Email/HP atau kata sandi salah'
              : (error.statusCode == 400
                  ? 'Format email atau nomor HP tidak valid'
                  : 'Login gagal. Silakan coba lagi.'),
        );
      } catch (_) {
        if (!mounted) return;
        snack(context, 'Tidak dapat masuk. Periksa koneksi atau akun.');
      } finally {
        if (mounted) {
          setState(() => _loginLoading = false);
        }
      }
      return;
    }

    setState(() => _loginLoading = true);

    try {
      final destination = await _auth.login(
        email: _id.text.trim(),
        password: _password.text,
      );

      if (!mounted) return;

      switch (destination) {
        case StaffDestination.rider:
          riderTab.value = 0;
          Navigator.of(context)
              .pushNamedAndRemoveUntil(AppRoutes.rider, (_) => false);
          break;
        case StaffDestination.checker:
          checkerTab.value = 0;
          Navigator.of(context)
              .pushNamedAndRemoveUntil(AppRoutes.checker, (_) => false);
          break;
        case StaffDestination.master:
          Navigator.of(context)
              .pushNamedAndRemoveUntil(AppRoutes.master, (_) => false);
          break;
      }
    } on UnsupportedStaffRoleException {
      if (!mounted) return;
      snack(context, 'Role akun petugas tidak memiliki akses.');
    } on ApiException catch (error) {
      if (!mounted) return;
      snack(
        context,
        error.statusCode == 401
            ? 'Email atau kata sandi salah'
            : 'Login gagal. Silakan coba lagi.',
      );
    } catch (_) {
      if (!mounted) return;
      snack(context, 'Tidak dapat masuk. Periksa koneksi atau akun.');
    } finally {
      if (mounted) {
        setState(() => _loginLoading = false);
      }
    }
  }

  void _ssoSheet() {
    snack(
      context,
      'SSO belum tersedia. Gunakan email dan kata sandi akun staf resmi.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final jakarta = GoogleFonts.plusJakartaSans();
    return Scaffold(
      backgroundColor: AppColors.loginBg,
      body: Stack(children: [
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 56),
                // Kotak logo kuning kecil
                Container(
                  width: 58,
                  height: 58,
                  color: AppColors.yellow,
                  alignment: Alignment.center,
                  child: const FittedBox(child: KopiKuyLogo(size: 24)),
                ),
                const SizedBox(height: 22),
                Text('Kopi Kuy',
                    style: jakarta.copyWith(
                        fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('Ngopi Jadi Lebih Mudah & Seru',
                    style:
                        jakarta.copyWith(fontSize: 14, color: AppColors.black)),
                const SizedBox(height: 28),
                // Kartu form
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.loginBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 10,
                          offset: Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _roleTabs(jakarta),
                      const SizedBox(height: 22),
                      Text('Masuk Akun',
                          style: jakarta.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy)),
                      const SizedBox(height: 22),
                      Text('Email atau Nomor HP',
                          style: jakarta.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF6B7280))),
                      const SizedBox(height: 8),
                      _field(
                        jakarta,
                        controller: _id,
                        icon: Icons.person_outline,
                        hint: _isCustomer
                            ? 'contoh@email.com atau +62 812…'
                            : 'Pak Dimas',
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Kata Sandi',
                              style: jakarta.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF6B7280))),
                          GestureDetector(
                            onTap: () => showForgotPasswordSheet(context),
                            child: Text('Lupa Kata Sandi?',
                                style: jakarta.copyWith(
                                    fontSize: 13, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _field(
                        jakarta,
                        controller: _password,
                        icon: Icons.lock_outline,
                        hint: '**********',
                        obscure: _hidePassword,
                        suffix: IconButton(
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: const Color(0xFF6B7280),
                          ),
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _loginLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.black,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            textStyle: jakarta.copyWith(
                                fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                          child: Text(_loginLoading ? 'Memproses...' : 'Masuk'),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(
                              child: Divider(color: AppColors.fieldBorder)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text('Atau masuk dengan',
                                style: jakarta.copyWith(
                                    fontSize: 13,
                                    color: const Color(0xFF6B7280))),
                          ),
                          const Expanded(
                              child: Divider(color: AppColors.fieldBorder)),
                        ],
                      ),
                      if (_isCustomer) ...[
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              snack(
                                context,
                                'Login Google belum tersedia. Gunakan email atau nomor HP dan kata sandi.',
                              );
                            },
                            icon: const GoogleLogo(size: 22),
                            label: const Text('Google (belum tersedia)'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.googleBg,
                              foregroundColor: AppColors.navy,
                              side: const BorderSide(
                                  color: AppColors.fieldBorder),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              textStyle: jakarta.copyWith(fontSize: 17),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (_isCustomer)
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, AppRoutes.signup),
                    child: Text.rich(
                      TextSpan(
                        text: 'Belum punya akun? ',
                        style: jakarta.copyWith(fontSize: 14),
                        children: [
                          TextSpan(
                              text: 'Sign up',
                              style: jakarta.copyWith(
                                  fontSize: 14, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: _ssoSheet,
                    child: Text.rich(
                      TextSpan(
                        text: 'Login ',
                        style: jakarta.copyWith(fontSize: 14),
                        children: [
                          TextSpan(
                              text: 'SSO',
                              style: jakarta.copyWith(
                                  fontSize: 14, fontWeight: FontWeight.w800)),
                          const TextSpan(text: ' (belum tersedia)'),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        const Positioned(top: 0, left: 0, child: BackArrow()),
      ]),
    );
  }

  Widget _roleTabs(TextStyle base) {
    Widget tab(String label, bool selected, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
              border: selected
                  ? Border.all(color: AppColors.black, width: 1.2)
                  : null,
            ),
            child: Text(label,
                style:
                    base.copyWith(fontSize: 14, fontWeight: FontWeight.w500)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.fieldBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          tab('Petugas', !_isCustomer,
              () => setState(() => _isCustomer = false)),
          tab('Customer', _isCustomer,
              () => setState(() => _isCustomer = true)),
        ],
      ),
    );
  }

  Widget _field(TextStyle base,
      {required IconData icon,
      required String hint,
      bool obscure = false,
      TextEditingController? controller,
      Widget? suffix}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: base.copyWith(fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: base.copyWith(fontSize: 16, color: const Color(0xFF6B7280)),
        prefixIcon: Icon(icon, color: const Color(0xFF4B5563)),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.fieldBg,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.black),
        ),
      ),
    );
  }
}
