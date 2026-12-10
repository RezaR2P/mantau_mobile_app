import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../domain/auth_failure.dart';
import 'auth_controller.dart';
import 'widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _isLoading = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Berhasil: sesi tersimpan dan router membuka Beranda
      await ref.read(authControllerProvider.notifier).register(
            _name.text.trim(),
            _email.text.trim(),
            _password.text,
          );
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      debugPrint('Daftar gagal: $e');
      if (mounted) setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Nama wajib diisi';
    if (name.length > 100) return 'Nama maksimal 100 karakter';
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Password wajib diisi';
    if (password.length < 8) return 'Password minimal 8 karakter';
    // Batas bcrypt di server dihitung dalam byte
    if (utf8.encode(password).length > 72) return 'Password terlalu panjang';
    return null;
  }

  String? _validateConfirm(String? value) =>
      value == _password.text ? null : 'Password tidak sama';

  @override
  Widget build(BuildContext context) {

    return AuthScaffold(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Daftar', style: AppText.title),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Buat akun untuk mulai memantau', style: AppText.body),
            ),
            const SizedBox(height: AppSpacing.lg),
            LabeledTextField(
              label: 'Nama',
              controller: _name,
              enabled: !_isLoading,
              textInputAction: TextInputAction.next,
              validator: _validateName,
            ),
            const SizedBox(height: AppSpacing.md),
            LabeledTextField(
              label: 'Email',
              hint: 'nama@email.com',
              controller: _email,
              enabled: !_isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: validateEmail,
            ),
            const SizedBox(height: AppSpacing.md),
            LabeledTextField(
              label: 'Password',
              hint: 'Minimal 8 karakter',
              controller: _password,
              enabled: !_isLoading,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.next,
              validator: _validatePassword,
              suffixIcon: IconButton(
                tooltip: _hidePassword
                    ? 'Tampilkan password'
                    : 'Sembunyikan password',
                icon: Icon(
                    _hidePassword ? PhosphorIconsRegular.eye : PhosphorIconsRegular.eyeSlash),
                onPressed: () =>
                    setState(() => _hidePassword = !_hidePassword),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            LabeledTextField(
              label: 'Ulangi password',
              controller: _confirm,
              enabled: !_isLoading,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              validator: _validateConfirm,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style:
                    AppText.body.copyWith(color: AppColors.alert),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Daftar',
              isLoading: _isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _isLoading ? null : () => context.go('/login'),
              child: const Text('Sudah punya akun? Masuk'),
            ),
          ],
        ),
      ),
    );
  }
}
