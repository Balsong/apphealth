import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/auth_provider.dart';
import 'router/router.dart';
import 'theme/app_theme.dart';

class FormaApp extends ConsumerWidget {
  const FormaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sync auth state → router redirect
    ref.listen<AsyncValue<bool>>(authProvider, (_, next) {
      authListenable.value = next.valueOrNull ?? false;
    });

    return MaterialApp.router(
      title: 'Forma',
      theme: appTheme(),
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
