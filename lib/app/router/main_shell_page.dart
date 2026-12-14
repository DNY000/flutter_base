/*
 * ==============================================================================
 * [MainShellPage] - Bottom Navigation Shell Giữ Nguyên State Từng Tab
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Bọc `StatefulNavigationShell` của GoRouter để giữ state & vị trí scroll giữa
 *   các tab chính (Home / Shop / Cart), kèm badge số lượng giỏ hàng theo thời gian thực.
 *
 * 🇬🇧 ENGLISH:
 * - Persistent Material 3 NavigationBar shell powered by GoRouter StatefulNavigationShell.
 * ==============================================================================
 */

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/shop/presentation/bloc/cart_bloc.dart';
import '../../features/shop/presentation/bloc/cart_state.dart';

class MainShellPage extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellPage({
    super.key,
    required this.navigationShell,
  });

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BlocSelector<CartBloc, CartState, int>(
        selector: (state) => state.totalItemCount,
        builder: (context, cartCount) {
          return NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              NavigationDestination(
                icon: Semantics(
                  identifier: 'nav_tab_home',
                  child: const Icon(Icons.home_outlined),
                ),
                selectedIcon: const Icon(Icons.home_rounded),
                label: 'tabs.home'.tr(),
              ),
              NavigationDestination(
                icon: Semantics(
                  identifier: 'nav_tab_shop',
                  child: const Icon(Icons.storefront_outlined),
                ),
                selectedIcon: const Icon(Icons.storefront_rounded),
                label: 'tabs.shop'.tr(),
              ),
              NavigationDestination(
                icon: Semantics(
                  identifier: 'nav_tab_cart',
                  child: Badge.count(
                    count: cartCount,
                    isLabelVisible: cartCount > 0,
                    child: const Icon(Icons.shopping_bag_outlined),
                  ),
                ),
                selectedIcon: Badge.count(
                  count: cartCount,
                  isLabelVisible: cartCount > 0,
                  child: const Icon(Icons.shopping_bag_rounded),
                ),
                label: 'tabs.cart'.tr(),
              ),
              NavigationDestination(
                icon: Semantics(
                  identifier: 'nav_tab_settings',
                  child: const Icon(Icons.settings_outlined),
                ),
                selectedIcon: const Icon(Icons.settings_rounded),
                label: 'tabs.settings'.tr(),
              ),
            ],
          );
        },
      ),
    );
  }
}
