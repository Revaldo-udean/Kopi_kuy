import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/api_client.dart';
import '../../core/services/customer_auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../models/user.dart';
import '../../widgets/back_arrow.dart';
import '../../widgets/sheets.dart';
import '../../widgets/topo_background.dart';

/// Layar 4: Sign up.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool _hidePass = true;
  bool _hideConfirm = true;
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  final _api = ApiClient();
  late final CustomerAuthService _customerAuth = CustomerAuthService(_api);
  final _customerStorage = CustomerSessionStorage();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _pass.dispose();
    _confirm.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_loading) return;
    final email = _email.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      snack(context, 'Masukkan email yang valid');
      return;
    }
    if (_phone.text.trim().length < 9) {
      snack(context, 'Nomor HP minimal 9 digit');
      return;
    }
    if (_pass.text.length < 6) {
      snack(context, 'Kata sandi minimal 6 karakter');
      return;
    }
    if (_pass.text != _confirm.text) {
      snack(context, 'Konfirmasi kata sandi tidak sama');
      return;
    }
    setState(() => _loading = true);
    try {
      final result = await _customerAuth.register(
        email: email,
        phone: _phone.text.trim(),
        password: _pass.text,
      );
      await _customerStorage.saveSession(result);
      UserProfile.instance.update(
        newName: result.customer.fullName,
        newPhone: result.customer.phone,
      );
      if (!mounted) return;
      snack(context, 'Akun berhasil dibuat, silakan masuk');
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    } on ApiException catch (error) {
      if (!mounted) return;
      snack(
        context,
        error.statusCode == 409
            ? 'Email atau nomor HP sudah terdaftar'
            : (error.statusCode == 400
                ? 'Periksa kembali format email, HP, atau password'
                : 'Registrasi gagal. Silakan coba lagi.'),
      );
    } catch (_) {
      if (!mounted) return;
      snack(context, 'Tidak dapat mendaftar. Periksa koneksi.');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rubik = GoogleFonts.rubik();
    final h = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: AppColors.white,
      resizeToAvoidBottomInset: true,
      body: Stack(children: [
        Column(
          children: [
            // Header kuning bergelombang + judul
            SizedBox(
              height: h * 0.30,
              child: Stack(
                children: [
                  ClipPath(
                    clipper: WaveClipper(),
                    child: const SizedBox.expand(child: TopoBackground()),
                  ),
                  Positioned(
                    left: 20,
                    bottom: 6,
                    child: Text('Sign up',
                        style: rubik.copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                          decoration: TextDecoration.underline,
                          decorationThickness: 2,
                        )),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field(
                        rubik, 'Email', Icons.mail_outline, 'contoh@email.com',
                        controller: _email,
                        active: true,
                        keyboard: TextInputType.emailAddress),
                    _field(rubik, 'Phone', Icons.phone_outlined,
                        '+62 812-3456-7890',
                        controller: _phone,
                        active: true,
                        keyboard: TextInputType.phone),
                    _field(rubik, 'Password', Icons.lock_outline, '**********',
                        controller: _pass,
                        obscure: _hidePass,
                        onToggle: () => setState(() => _hidePass = !_hidePass)),
                    _field(rubik, 'Confirm Password', Icons.lock_outline,
                        '**********',
                        controller: _confirm,
                        obscure: _hideConfirm,
                        onToggle: () =>
                            setState(() => _hideConfirm = !_hideConfirm)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _signUp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.black,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          textStyle: rubik.copyWith(
                              fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                        child: const Text('Sign up'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          Navigator.of(context).pushReplacementNamed('/login');
                        }
                      },
                      child: Text.rich(
                        TextSpan(
                          text: 'Already have an Account! ',
                          style: rubik.copyWith(
                              fontSize: 15, color: const Color(0xFF6B6B6B)),
                          children: [
                            TextSpan(
                                text: 'Sign in',
                                style: rubik.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.black)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const Positioned(top: 0, left: 0, child: BackArrow()),
      ]),
    );
  }

  Widget _field(TextStyle base, String label, IconData icon, String hint,
      {bool active = false,
      bool obscure = false,
      VoidCallback? onToggle,
      TextEditingController? controller,
      TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: base.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark)),
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboard,
            style: base.copyWith(fontSize: 16, color: AppColors.textDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle:
                  base.copyWith(fontSize: 16, color: const Color(0xFF6B7280)),
              prefixIcon: Icon(icon, color: const Color(0xFF555555), size: 20),
              suffixIcon: onToggle == null
                  ? null
                  : IconButton(
                      icon: Icon(
                          obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.grey,
                          size: 20),
                      onPressed: onToggle),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(
                    color: active ? AppColors.black : const Color(0xFFBDBDBD),
                    width: active ? 2 : 1),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.black, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
