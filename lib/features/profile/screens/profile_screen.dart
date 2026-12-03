import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/snack.dart';
import '../../auth/providers/auth_provider.dart';
import '../../shell/widgets/shell_scope.dart';

/// Profile tab: validated form for name, phone and address, saved to
/// users/{uid}. Phone and address will prefill the checkout form (M3).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  String? _filledFor; // uid the fields were filled for

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = context.watch<AuthProvider>().user;
    // Fill the fields once per user (the profile may arrive after the first build).
    if (user != null && _filledFor != user.uid) {
      _filledFor = user.uid;
      _name.text = user.displayName;
      _phone.text = user.phone ?? '';
      _address.text = user.address ?? '';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile(displayName: _name.text, phone: _phone.text, address: _address.text);
    if (!mounted) return;
    ok ? showMessageSnack(context, AppLocalizations.of(context).profile_saved) : showErrorSnack(context, auth.error!);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();
    // Phone and address are optional here, but must be valid when filled.
    String? optional(String? v, String? Function(String?) check) => (v == null || v.trim().isEmpty) ? null : check(v);

    return Scaffold(
      appBar: shellAppBar(context, l.profile_title),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.email_outlined),
                title: Text(l.profile_email),
                subtitle: Text(auth.user?.email ?? ''),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l.profile_name, prefixIcon: const Icon(Icons.person_outline)),
                validator: (v) => Validators.required(v)?.text(l),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: l.profile_phone, hintText: '+216 12345678', prefixIcon: const Icon(Icons.phone_outlined)),
                validator: (v) => optional(v, (x) => Validators.tunisianPhone(x)?.text(l)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                minLines: 2,
                maxLines: 3,
                decoration: InputDecoration(labelText: l.profile_address, prefixIcon: const Icon(Icons.home_outlined)),
                validator: (v) => optional(v, (x) => Validators.address(x)?.text(l)),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: auth.isLoading ? null : _save,
                icon: auth.isLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Icon(Icons.save_outlined),
                label: Text(l.common_save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
