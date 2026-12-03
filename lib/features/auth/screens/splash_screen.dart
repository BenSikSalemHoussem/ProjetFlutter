import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../providers/auth_provider.dart';

/// Screen 1: Lottie animation while Firebase restores the session.
/// Waits at least 1.5 s AND until auth + role are known, then goes to
/// /home (signed in) or /login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    final auth = context.read<AuthProvider>();
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 1500)),
      _waitUntilReady(auth),
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(auth.isSignedIn ? Routes.home : Routes.login);
  }

  Future<void> _waitUntilReady(AuthProvider auth) {
    if (auth.isReady) return Future.value();
    final done = Completer<void>();
    void listener() {
      if (auth.isReady && !done.isCompleted) {
        auth.removeListener(listener);
        done.complete();
      }
    }

    auth.addListener(listener);
    return done.future;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Lottie.asset('assets/lottie/splash.json', width: 200, height: 200),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context).appTitle,
              style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
