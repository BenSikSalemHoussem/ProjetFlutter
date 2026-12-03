import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../app/route_args.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/snack.dart';
import '../../menu/models/meal.dart';
import '../../menu/providers/menu_provider.dart';
import '../../menu/widgets/meal_image.dart';
import '../providers/admin_provider.dart';

/// Admin meal edit (screen #15): price in TND (validated, saved in millimes)
/// and availability. Name, category and picture belong to the seed.
class AdminMealEditScreen extends StatefulWidget {
  const AdminMealEditScreen({super.key, required this.args});
  final MealArgs args;

  @override
  State<AdminMealEditScreen> createState() => _AdminMealEditScreenState();
}

class _AdminMealEditScreenState extends State<AdminMealEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _price;
  late bool _available;

  @override
  void initState() {
    super.initState();
    final meal = context.read<MenuProvider>().mealById(widget.args.mealId);
    _price = TextEditingController(text: meal == null ? '' : (meal.priceMillimes / 1000).toStringAsFixed(3));
    _available = meal?.available ?? true;
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final admin = context.read<AdminProvider>();
    final ok = await admin.updateMeal(
      widget.args.mealId,
      priceMillimes: parseTndToMillimes(_price.text),
      available: _available,
    );
    if (!mounted) return;
    if (ok) {
      showMessageSnack(context, l.admin_saved);
      Navigator.of(context).pop();
    } else if (admin.error != null) {
      showErrorSnack(context, admin.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final meal = context.select<MenuProvider, Meal?>((m) => m.mealById(widget.args.mealId));
    final saving = context.select<AdminProvider, bool>((a) => a.isLoading);
    final offline = context.select<ConnectivityService, bool>((c) => c.isOffline);

    return Scaffold(
      appBar: AppBar(title: Text(l.admin_mealEditTitle)),
      body: meal == null
          ? Center(child: Text(l.meal_notFound))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: MealImage(url: meal.thumbUrl, height: 180),
                  ),
                  const SizedBox(height: 12),
                  Text(meal.localizedName(lang), style: Theme.of(context).textTheme.titleLarge),
                  Text(l.admin_currentPrice(formatMillimes(meal.priceMillimes, lang))),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _price,
                    enabled: !saving,
                    decoration: InputDecoration(labelText: l.admin_price, suffixText: 'TND', prefixIcon: const Icon(Icons.sell_outlined)),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => Validators.priceTnd(v)?.text(l),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.admin_available),
                    value: _available,
                    onChanged: saving ? null : (v) => setState(() => _available = v),
                  ),
                  if (offline) Text(l.error_offline, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ),
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: meal == null || saving || offline ? null : _save,
            child: saving
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(l.common_save),
          ),
        ),
      ),
    );
  }
}
