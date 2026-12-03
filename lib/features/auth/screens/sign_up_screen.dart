import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/snack.dart';
import '../providers/auth_provider.dart';

/// Screen 3: create an account with name, email and password (all validated).
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.signUp(_name.text, _email.text, _password.text);
    if (!mounted) return;
    ok
        ? Navigator.of(context).pushNamedAndRemoveUntil(Routes.home, (_) => false)
        : showErrorSnack(context, auth.error!);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final loading = context.watch<AuthProvider>().isLoading;
    final eye = IconButton(
      tooltip: _obscure ? l.auth_showPassword : l.auth_hidePassword,
      icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
      onPressed: () => setState(() => _obscure = !_obscure),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.auth_signUpTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: l.auth_name, prefixIcon: const Icon(Icons.person_outline)),
                  validator: (v) => Validators.required(v)?.text(l),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l.auth_email, prefixIcon: const Icon(Icons.email_outlined)),
                  validator: (v) => Validators.email(v)?.text(l),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l.auth_password,
                    helperText: l.error_password,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: eye,
                  ),
                  validator: (v) => Validators.password(v)?.text(l),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirm,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(labelText: l.auth_confirmPassword, prefixIcon: const Icon(Icons.lock_outline)),
                  validator: (v) => Validators.confirmPassword(v, _password.text)?.text(l),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: loading ? null : _submit,
                  child: loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Text(l.auth_signUp),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(l.auth_haveAccount),
                    TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.auth_login)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
