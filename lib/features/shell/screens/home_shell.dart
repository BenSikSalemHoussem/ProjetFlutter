import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/offline_banner.dart';
import '../../ads/widgets/banner_ad_widget.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../notifications/notification_router.dart';
import '../../cart/screens/cart_screen.dart';
import '../../orders/screens/orders_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../widgets/app_drawer.dart';
import '../widgets/menu_tab_navigator.dart';
import '../widgets/shell_scope.dart';

/// Lets a screen pushed over the shell choose the tab shown when it comes
/// back (e.g. "Back to menu" after an order). 0 = Menu.
final ValueNotifier<int> shellTabRequest = ValueNotifier<int>(-1);

/// Signed-in home: Drawer + BottomNavigationBar + 4 tabs kept alive in an
/// IndexedStack, with the cart count as a badge and the test banner ad
/// under the tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _menuNavigatorKey = GlobalKey<NavigatorState>();
  int _index = 0;

  /// uid this shell last gave to NotificationRouter. Right after a sign-in
  /// the profile is still loading (user == null), so the uid is followed in
  /// build() instead of being read once in initState.
  String? _routerUid;

  void _syncRouter(String? uid) {
    if (uid == _routerUid) return;
    _routerUid = uid;
    // After the frame: the shell is on screen, a pending tap can open its order.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) NotificationRouter.instance.attachShell(this, uid);
    });
  }

  @override
  void initState() {
    super.initState();
    shellTabRequest.addListener(_onTabRequest);
  }

  void _onTabRequest() {
    final i = shellTabRequest.value;
    if (i < 0 || !mounted) return;
    shellTabRequest.value = -1;
    _onTabTapped(i);
  }

  @override
  void dispose() {
    shellTabRequest.removeListener(_onTabRequest);
    NotificationRouter.instance.detachShell(this);
    super.dispose();
  }

  /// Android Back: 1) pop inside the Menu tab, 2) go back to the Menu tab,
  /// 3) leave the app.
  void _onBack(bool didPop) {
    if (didPop) return;
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState!.closeDrawer();
    } else if (_index == 0 && (_menuNavigatorKey.currentState?.canPop() ?? false)) {
      _menuNavigatorKey.currentState!.pop();
    } else if (_index != 0) {
      setState(() => _index = 0);
    } else {
      SystemNavigator.pop();
    }
  }

  void _onTabTapped(int i) {
    // Tapping Menu again while on Menu returns to the list.
    if (i == 0 && _index == 0) _menuNavigatorKey.currentState?.popUntil((r) => r.isFirst);
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cartCount = context.select<CartProvider, int>((c) => c.count);
    _syncRouter(context.select<AuthProvider, String?>((a) => a.user?.uid));
    Widget cartIcon(IconData icon) => Badge(
          isLabelVisible: cartCount > 0,
          label: Text('$cartCount'),
          child: Icon(icon),
        );
    return PopScope(
      canPop: false,
      onPopInvoked: _onBack,
      child: ShellScope(
        openDrawer: () => _scaffoldKey.currentState?.openDrawer(),
        child: Scaffold(
          key: _scaffoldKey,
          drawer: const AppDrawer(),
          body: Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: [
                    MenuTabNavigator(navigatorKey: _menuNavigatorKey),
                    const CartScreen(),
                    const OrdersScreen(),
                    const ProfileScreen(),
                  ],
                ),
              ),
              // Bonus B1: "offline" strip, animated. At the bottom: at the top
              // it would sit under the status bar (each tab has its own AppBar).
              const OfflineBanner(),
              // Test banner ad, under the tabs' content (M5).
              const BannerAdWidget(),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _index,
            onTap: _onTabTapped,
            items: [
              BottomNavigationBarItem(icon: const Icon(Icons.restaurant_menu_outlined), activeIcon: const Icon(Icons.restaurant_menu), label: l.nav_menu),
              BottomNavigationBarItem(icon: cartIcon(Icons.shopping_cart_outlined), activeIcon: cartIcon(Icons.shopping_cart), label: l.nav_cart),
              BottomNavigationBarItem(icon: const Icon(Icons.receipt_long_outlined), activeIcon: const Icon(Icons.receipt_long), label: l.nav_orders),
              BottomNavigationBarItem(icon: const Icon(Icons.person_outline), activeIcon: const Icon(Icons.person), label: l.nav_profile),
            ],
          ),
        ),
      ),
    );
  }
}
