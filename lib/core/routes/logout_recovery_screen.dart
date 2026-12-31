import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/session_lifecycle.dart';

class LogoutRecoveryScreen extends StatefulWidget {
  const LogoutRecoveryScreen({
    super.key,
    required this.resetTab,
    required this.isStaff,
    this.cleanup,
  });

  final VoidCallback resetTab;
  final bool isStaff;
  final Future<bool> Function()? cleanup;

  @override
  State<LogoutRecoveryScreen> createState() => _LogoutRecoveryScreenState();
}

class _LogoutRecoveryScreenState extends State<LogoutRecoveryScreen> {
  bool _busy = true;
  bool _running = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recover();
    });
  }

  Future<bool> _clearSessions() async {
    final api = ApiClient();

    try {
      return await SessionLifecycle(api).clearPreviousSessions();
    } finally {
      api.close();
    }
  }

  Future<void> _recover() async {
    if (_running || !mounted) return;

    _running = true;
    setState(() => _busy = true);

    try {
      final serverConfirmed = await (widget.cleanup ?? _clearSessions)();

      if (!mounted) return;

      widget.resetTab();

      final messenger = ScaffoldMessenger.of(context);

      Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
        '/login',
        (_) => false,
        arguments: widget.isStaff ? 'petugas' : null,
      );

      if (!serverConfirmed) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Sesi lokal dihapus. Logout server belum terkonfirmasi.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
      }
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_busy)
                    const CircularProgressIndicator()
                  else
                    const Icon(Icons.lock_outline, size: 48),
                  const SizedBox(height: 24),
                  Text(
                    _busy
                        ? 'Sedang mengakhiri sesi...'
                        : 'Logout belum selesai.',
                    textAlign: TextAlign.center,
                  ),
                  if (!_busy) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Akses dashboard diblokir sampai sesi lokal berhasil dibersihkan.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _recover,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
