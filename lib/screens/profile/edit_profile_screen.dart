import 'package:flutter/material.dart';

import '../../widgets/profile_photo.dart';

import '../../core/theme/app_colors.dart';
import '../../models/user.dart';
import '../../widgets/flow_header.dart';
import '../../widgets/sheets.dart';

/// Ubah Profil: nama, nomor HP, kata sandi baru.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _user = UserProfile.instance;
  late final _name = TextEditingController(text: _user.name);
  late final _phone = TextEditingController(text: _user.phone);
  final _password = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) {
      snack(context, 'Nama tidak boleh kosong');
      return;
    }
    if (_password.text.isNotEmpty && _password.text.length < 6) {
      snack(context, 'Kata sandi minimal 6 karakter');
      return;
    }
    _user.update(newName: _name.text, newPhone: _phone.text);
    snack(context, 'Profil disimpan');
    Navigator.pop(context);
  }

  Widget _field(String label, TextEditingController c,
      {TextInputType? type, bool obscure = false, Widget? suffix}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.coffeeDark)),
          const SizedBox(height: 6),
          TextField(
            controller: c,
            keyboardType: type,
            obscureText: obscure,
            decoration: InputDecoration(
              suffixIcon: suffix,
              filled: true,
              fillColor: AppColors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(
        children: [
          const FlowHeader(title: 'Ubah Profil', subtitle: 'Nama, nomor HP, kata sandi'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: ListenableBuilder(
                    listenable: _user,
                    builder: (context, _) => Column(children: [
                      PhotoAvatar(
                        bytes: _user.photo,
                        letter: _user.initial,
                        size: 84,
                        showEditBadge: true,
                        onTap: () => changeProfilePhoto(context,
                            current: _user.photo, onChanged: _user.setPhoto),
                      ),
                      TextButton(
                        onPressed: () => changeProfilePhoto(context,
                            current: _user.photo, onChanged: _user.setPhoto),
                        child: const Text('Ganti foto'),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 24),
                _field('Nama', _name),
                _field('Nomor HP', _phone, type: TextInputType.phone),
                _field('Kata sandi baru (opsional)', _password,
                    obscure: _hide,
                    suffix: IconButton(
                      icon: Icon(
                          _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _hide = !_hide),
                    )),
                const SizedBox(height: 10),
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.coffeeDark,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                      textStyle:
                          const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    child: const Text('Simpan'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
