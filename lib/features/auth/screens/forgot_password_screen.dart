import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/snack.dart';
import '../providers/auth_provider.dart';

/// Screen 4: sends a Firebase password-reset email.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.sendPasswordReset(_email.text);
    if (!mounted) return;
    if (ok) {
      setState(() => _sent = true);
      showMessageSnack(context, AppLocalizations.of(context).auth_linkSent(_email.text.trim()));
    } else {
      showErrorSnack(context, auth.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final loading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l.auth_forgotTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: _sent
                ? Column(
                    key: const ValueKey('sent'),
                    children: [
                      Icon(Icons.mark_email_read_outlined, size: 72, color: theme.colorScheme.primary),
                      const SizedBox(height: 16),
                      Text(l.auth_linkSent(_email.text.trim()), textAlign: TextAlign.center),
                      const SizedBox(height: 24),
                      FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.auth_backToLogin)),
                    ],
                  )
                : Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l.auth_forgotHint),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(labelText: l.auth_email, prefixIcon: const Icon(Icons.email_outlined)),
                          validator: (v) => Validators.email(v)?.text(l),
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: loading ? null : _submit,
                          child: loading
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                              : Text(l.auth_sendLink),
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
