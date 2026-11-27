import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool _register = false, _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = ref.read(apiProvider);
    try {
      if (_register) {
        await api.register(_email.text.trim(), _pass.text, _name.text.trim());
      } else {
        await api.login(_email.text.trim(), _pass.text);
      }
      if (mounted) markSignedIn(ref);
    } on DioException catch (e) {
      final d = e.response?.data;
      setState(() => _error = d is Map && d['detail'] is String ? d['detail'] : 'Connexion impossible (${e.message})');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.forest,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(28),
          children: [
            const SizedBox(height: 40),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(22)),
              child: const Icon(Icons.eco, color: AppColors.forest, size: 34),
            ),
            const SizedBox(height: 28),
            Text('NutriScan AI', style: tt.displaySmall?.copyWith(color: AppColors.cream, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Scan your food.\nUnderstand your nutrition.', style: tt.titleMedium?.copyWith(color: AppColors.mint, height: 1.35)),
            const SizedBox(height: 40),
            if (_register) ...[
              TextField(controller: _name, decoration: const InputDecoration(hintText: 'Prénom')),
              const SizedBox(height: 12),
            ],
            TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: _pass, obscureText: true, decoration: const InputDecoration(hintText: 'Mot de passe (8+ caractères)')),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: AppColors.peach))),
            const SizedBox(height: 24),
            FilledButton(onPressed: _busy ? null : _submit, child: Text(_register ? 'Créer mon compte' : 'Se connecter')),
            TextButton(
              onPressed: () => setState(() => _register = !_register),
              child: Text(_register ? "J'ai déjà un compte" : 'Nouveau ? Créer un compte', style: const TextStyle(color: AppColors.mint)),
            ),
          ],
        ),
      ),
    );
  }
}
