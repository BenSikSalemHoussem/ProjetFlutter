import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../bonus/ai/ai_assistant_screen.dart';
import '../features/admin/screens/admin_meal_edit_screen.dart';
import '../features/admin/screens/admin_orders_screen.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/sign_up_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/menu/screens/meal_detail_screen.dart';
import '../features/orders/screens/checkout_screen.dart';
import '../features/orders/screens/order_confirmation_screen.dart';
import '../features/orders/screens/order_tracking_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import '../features/shell/screens/home_shell.dart';
import 'route_args.dart';

/// Root navigator key: lets code outside widgets (logout, notification taps
/// in M4) navigate without a BuildContext.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Names of the root routes. The splash is "/" so nothing sits under it.
class Routes {
  Routes._();
  static const splash = '/';
  static const login = '/login';
  static const signUp = '/signup';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const meal = '/meal';
  static const checkout = '/checkout';
  static const orderConfirmation = '/order-confirmation';
  static const orderTracking = '/order-tracking';
  static const settings = '/settings';
  static const adminOrders = '/admin/orders';
  static const adminMealEdit = '/admin/meal-edit';
  static const aiAssistant = '/ai'; // bonus B2
}

/// Builds every root route and reads its typed argument.
Route<dynamic> onGenerateRoute(RouteSettings settings) {
  Widget page;
  switch (settings.name) {
    case Routes.splash:
      page = const SplashScreen();
    case Routes.login:
      page = const LoginScreen();
    case Routes.signUp:
      page = const SignUpScreen();
    case Routes.forgotPassword:
      page = const ForgotPasswordScreen();
    case Routes.home:
      page = const HomeShell();
    case Routes.meal:
      page = MealDetailScreen(args: settings.arguments as MealArgs);
    case Routes.checkout:
      page = const CheckoutScreen();
    case Routes.orderConfirmation:
      page = OrderConfirmationScreen(args: settings.arguments as OrderArgs);
    case Routes.orderTracking:
      page = OrderTrackingScreen(args: settings.arguments as OrderArgs);
    case Routes.settings:
      page = const SettingsScreen();
    case Routes.adminOrders:
      page = const AdminOrdersScreen();
    case Routes.adminMealEdit:
      page = AdminMealEditScreen(args: settings.arguments as MealArgs);
    case Routes.aiAssistant:
      page = const AiAssistantScreen();
    default:
      page = const _NotFoundScreen();
  }
  return MaterialPageRoute(builder: (_) => page, settings: settings);
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(AppLocalizations.of(context).common_notFound)),
      );
}
