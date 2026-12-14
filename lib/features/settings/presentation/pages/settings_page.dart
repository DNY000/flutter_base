import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/cubit/app_settings_cubit.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/app_review_service.dart';
import '../../../../core/services/biometric_service.dart';
import '../../../../core/services/device_info_service.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../../shared/extensions/context_ext.dart';
import '../../../auth/auth.dart';

class SettingsPage extends StatefulWidget {
  final ILocalStorage? localStorage;
  final IBiometricService? biometricService;
  final IDeviceInfoService? deviceInfoService;
  final IAppReviewService? appReviewService;

  const SettingsPage({
    super.key,
    this.localStorage,
    this.biometricService,
    this.deviceInfoService,
    this.appReviewService,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const String _biometricPrefKey = 'BIOMETRIC_ENABLED';

  bool _biometricSupported = false;
  bool _biometricEnabled = false;
  AppDeviceMetadata? _metadata;

  ILocalStorage get _storage => widget.localStorage ?? sl<ILocalStorage>();
  IBiometricService get _biometric =>
      widget.biometricService ?? sl<IBiometricService>();
  IDeviceInfoService get _deviceInfo =>
      widget.deviceInfoService ?? sl<IDeviceInfoService>();
  IAppReviewService get _review =>
      widget.appReviewService ?? sl<IAppReviewService>();

  @override
  void initState() {
    super.initState();
    _biometricEnabled = _storage.getBool(_biometricPrefKey) ?? false;
    unawaited(_loadDeviceState());
  }

  Future<void> _loadDeviceState() async {
    final supported = await _biometric.isBiometricAvailable();
    final metadata = await _deviceInfo.getMetadata();
    if (!mounted) return;
    setState(() {
      _biometricSupported = supported;
      _metadata = metadata;
    });
  }

  Future<void> _onBiometricChanged(bool value) async {
    if (value) {
      final authenticated = await _biometric.authenticate(
        localizedReason: 'settings.biometric_reason'.tr(),
      );
      if (!authenticated) {
        if (mounted) {
          context.showSnackBar('settings.biometric_failed'.tr(), isError: true);
        }
        return;
      }
    }
    await _storage.setBool(_biometricPrefKey, value);
    if (!mounted) return;
    setState(() => _biometricEnabled = value);
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('settings.delete_account_title'.tr()),
        content: Text('settings.delete_account_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<AuthBloc>().add(AuthDeleteAccountRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocListener<AuthBloc, AuthState>(
        listenWhen: (_, state) =>
            state.status == AuthStatus.authenticated &&
            state.errorMessage != null,
        listener: (context, state) => ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.errorMessage!))),
        child: Scaffold(
          appBar: AppBar(title: Text('settings.title'.tr())),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Giao diện (Theme Mode)
              Text(
                'settings.appearance'.tr(),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              BlocBuilder<AppSettingsCubit, AppSettingsState>(
                builder: (context, state) {
                  return SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('settings.theme_system'.tr()),
                        icon: const Icon(Icons.brightness_auto_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('settings.theme_light'.tr()),
                        icon: const Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('settings.theme_dark'.tr()),
                        icon: const Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {state.themeMode},
                    onSelectionChanged: (selection) {
                      unawaited(
                        context
                            .read<AppSettingsCubit>()
                            .setThemeMode(selection.first),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 24),

              // 2. Ngôn ngữ & Bảo mật
              Text(
                'settings.preferences'.tr(),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.language_rounded),
                      title: Text('home.language_switch'.tr()),
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: EasyLocalization.of(context)
                                  ?.locale
                                  .languageCode ??
                              _storage.getLanguageCode(),
                          items: const [
                            DropdownMenuItem(
                                value: 'vi', child: Text('Tiếng Việt')),
                            DropdownMenuItem(
                                value: 'en', child: Text('English')),
                          ],
                          onChanged: (code) async {
                            if (code == null) return;
                            if (EasyLocalization.of(context) != null) {
                              await context.setLocale(Locale(code));
                            }
                            await _storage.setLanguageCode(code);
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.fingerprint_rounded),
                      title: Text('settings.biometric_lock'.tr()),
                      subtitle: Text(
                        _biometricSupported
                            ? 'settings.biometric_subtitle'.tr()
                            : 'settings.biometric_unavailable'.tr(),
                      ),
                      value: _biometricEnabled,
                      onChanged:
                          _biometricSupported ? _onBiometricChanged : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 3. Thông tin ứng dụng & Đánh giá
              Text(
                'settings.about'.tr(),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.star_outline_rounded),
                      title: Text('settings.rate_app'.tr()),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => unawaited(_review.openStoreListing()),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: Text('settings.app_version'.tr()),
                      trailing: Text(
                        _metadata?.fullVersion ?? '1.0.0+1',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 4. Tài khoản (Logout + Delete Account)
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    Semantics(
                      identifier: 'settings_logout_tile',
                      child: ListTile(
                        leading: const Icon(Icons.logout_rounded),
                        title: Text('auth.logout'.tr()),
                        onTap: () =>
                            context.read<AuthBloc>().add(AuthLogoutRequested()),
                      ),
                    ),
                    const Divider(height: 1),
                    Semantics(
                      identifier: 'settings_delete_account_tile',
                      child: ListTile(
                        leading: Icon(
                          Icons.delete_forever_rounded,
                          color: colorScheme.error,
                        ),
                        title: Text(
                          'settings.delete_account'.tr(),
                          style: TextStyle(color: colorScheme.error),
                        ),
                        onTap: _confirmDeleteAccount,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ));
  }
}
