import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../app/route_args.dart';
import '../../app/routes.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/network/server_exceptions.dart';
import '../../core/utils/firebase_error_messages.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/snack.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/menu/models/meal.dart';
import '../../features/menu/providers/menu_provider.dart';
import '../../features/menu/widgets/meal_image.dart';
import 'ai_service.dart';

/// Bonus B2 (screen reached from the Drawer): the customer describes what
/// they feel like eating, Gemini (through the worker) picks 1-3 dishes.
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key, this.service});

  /// Injected in tests.
  final AiService? service;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  late final AiService _service = widget.service ?? AiService();
  final _formKey = GlobalKey<FormState>();
  final _text = TextEditingController();
  bool _sending = false;
  List<AiSuggestion> _results = const [];
  bool _visible = false; // drives the fade-in of the result cards

  static const maxLength = 300;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l = AppLocalizations.of(context);
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    setState(() {
      _sending = true;
      _visible = false;
    });
    try {
      final answer = await _service.ask(
        uid: uid,
        text: _text.text,
        locale: Localizations.localeOf(context).languageCode,
      );
      if (!mounted) return;
      setState(() => _results = answer.suggestions);
      // Next frame: opacity 0 -> 1, so the cards fade in.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _visible = true);
      });
      if (answer.suggestions.isEmpty) {
        showMessageSnack(context, l.ai_noResult);
      } else if (answer.fromFallback) {
        showMessageSnack(context, l.ai_fallbackInfo);
      }
    } on AiRejected catch (e) {
      if (mounted) showMessageSnack(context, e.code == 'rate-limited' ? l.ai_rateLimited : l.ai_error);
    } on ServerTimeout {
      if (mounted) showMessageSnack(context, l.ai_serverTimeout);
    } catch (e) {
      if (mounted) showErrorSnack(context, messageForError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offline = context.select<ConnectivityService, bool>((c) => c.isOffline);
    final examples = [l.ai_example1, l.ai_example2, l.ai_example3];
    return Scaffold(
      appBar: AppBar(title: Text(l.ai_title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.ai_intro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final e in examples)
                ActionChip(
                  label: Text(e),
                  onPressed: _sending ? null : () => setState(() => _text.text = e),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _text,
              maxLength: maxLength,
              minLines: 2,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onFieldSubmitted: (_) => _ask(),
              decoration: InputDecoration(
                labelText: l.ai_hint,
                prefixIcon: const Icon(Icons.auto_awesome_outlined),
              ),
              validator: (v) => Validators.required(v)?.text(l),
            ),
          ),
          if (offline)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(l.error_offline, style: TextStyle(color: theme.colorScheme.error)),
            ),
          FilledButton.icon(
            onPressed: _sending || offline ? null : _ask,
            icon: _sending
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send),
            label: Text(_sending ? l.ai_thinking : l.ai_send),
          ),
          const SizedBox(height: 20),
          for (final (i, s) in _results.indexed) _resultCard(context, s, i),
        ],
      ),
    );
  }

  Widget _resultCard(BuildContext context, AiSuggestion s, int index) {
    final meal = context.select<MenuProvider, Meal?>((m) => m.mealById(s.mealId));
    if (meal == null) return const SizedBox.shrink();
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final tag = 'ai-${meal.id}';
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      // Staggered: each card a little after the previous one.
      duration: Duration(milliseconds: 350 + 150 * index),
      curve: Curves.easeOut,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => Navigator.of(context).pushNamed(Routes.meal, arguments: MealArgs(meal.id, heroTag: tag)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(tag: tag, child: MealImage(url: meal.thumbUrl, width: 96, height: 96)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(meal.localizedName(lang), style: theme.textTheme.titleMedium),
                      Text(
                        formatMillimes(meal.priceMillimes, lang),
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary),
                      ),
                      const SizedBox(height: 4),
                      Text(s.reason, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
