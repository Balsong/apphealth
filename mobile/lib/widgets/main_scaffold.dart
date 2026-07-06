import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  static const _tabs = [
    _Tab(path: '/home', label: 'Home', icon: _HomeIcon()),
    _Tab(path: '/nutrition', label: 'Nutrition', icon: _NutritionIcon()),
    _Tab(path: '/progress', label: 'Progress', icon: _ProgressIcon()),
    _Tab(path: '/profile', label: 'Profile', icon: _ProfileIcon()),
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    for (int i = 0; i < _tabs.length; i++) {
      if (location.startsWith(_tabs[i].path)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentIndex(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 56,
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final active = i == current;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => context.go(_tabs[i].path),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _tabs[i].icon.colored(
                          active ? AppColors.primary : const Color(0x663C3C43),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _tabs[i].label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: active
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: active
                                ? AppColors.primary
                                : const Color(0x663C3C43),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab {
  final String path;
  final String label;
  final _NavIcon icon;
  const _Tab({required this.path, required this.label, required this.icon});
}

abstract class _NavIcon {
  const _NavIcon();
  Widget colored(Color color);
}

class _HomeIcon extends _NavIcon {
  const _HomeIcon();
  @override
  Widget colored(Color color) => Icon(Icons.home_rounded, color: color, size: 24);
}

class _NutritionIcon extends _NavIcon {
  const _NutritionIcon();
  @override
  Widget colored(Color color) => Icon(Icons.restaurant_rounded, color: color, size: 24);
}

class _ProgressIcon extends _NavIcon {
  const _ProgressIcon();
  @override
  Widget colored(Color color) => Icon(Icons.bar_chart_rounded, color: color, size: 24);
}

class _ProfileIcon extends _NavIcon {
  const _ProfileIcon();
  @override
  Widget colored(Color color) => Icon(Icons.person_rounded, color: color, size: 24);
}
