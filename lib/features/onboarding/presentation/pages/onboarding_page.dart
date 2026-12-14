import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/storage/local_storage.dart';

class _OnboardingSlide {
  final IconData icon;
  final String titleKey;
  final String descKey;

  const _OnboardingSlide({
    required this.icon,
    required this.titleKey,
    required this.descKey,
  });
}

class OnboardingPage extends StatefulWidget {
  final ILocalStorage? localStorage;
  final VoidCallback? onCompleted;

  const OnboardingPage({
    super.key,
    this.localStorage,
    this.onCompleted,
  });

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      icon: Icons.layers_rounded,
      titleKey: 'onboarding.slide1_title',
      descKey: 'onboarding.slide1_desc',
    ),
    _OnboardingSlide(
      icon: Icons.bolt_rounded,
      titleKey: 'onboarding.slide2_title',
      descKey: 'onboarding.slide2_desc',
    ),
    _OnboardingSlide(
      icon: Icons.verified_user_rounded,
      titleKey: 'onboarding.slide3_title',
      descKey: 'onboarding.slide3_desc',
    ),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final storage = widget.localStorage ?? sl<ILocalStorage>();
    await storage.setIsFirstInstall(false);
    if (!mounted) return;
    if (widget.onCompleted != null) {
      widget.onCompleted!();
    } else {
      context.go(RouteNames.login);
    }
  }

  void _onNextPressed() {
    if (_currentPage < _slides.length - 1) {
      unawaited(
        _pageController.nextPage(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      unawaited(_completeOnboarding());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  identifier: 'onboarding_skip_button',
                  child: TextButton(
                    onPressed: _completeOnboarding,
                    child: Text('onboarding.skip'.tr()),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            slide.icon,
                            size: 56,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          slide.titleKey.tr(),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.descKey.tr(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (index) {
                  final active = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? colorScheme.primary
                          : colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: Semantics(
                  identifier: isLastPage
                      ? 'onboarding_get_started_button'
                      : 'onboarding_next_button',
                  child: FilledButton(
                    onPressed: _onNextPressed,
                    child: Text(
                      isLastPage
                          ? 'onboarding.get_started'.tr()
                          : 'onboarding.next'.tr(),
                    ),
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
