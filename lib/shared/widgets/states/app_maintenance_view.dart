/*
 * ==============================================================================
 * [AppMaintenanceView] - Màn Hình Chặn Bảo Trì Hệ Thống & Bắt Buộc Cập Nhật
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Hiển thị khi Remote Config bật `isMaintenanceMode` hoặc yêu cầu `forceUpdate`.
 *
 * 🇬🇧 ENGLISH:
 * - Full-screen blocking UI for maintenance mode and mandatory app updates.
 * ==============================================================================
 */

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/app_version_checker.dart';

class AppMaintenanceView extends StatelessWidget {
  final AppLaunchGuardStatus status;
  final String? message;
  final String? supportHotline;
  final VoidCallback? onPrimaryAction;

  const AppMaintenanceView({
    super.key,
    required this.status,
    this.message,
    this.supportHotline,
    this.onPrimaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final isForceUpdate = status == AppLaunchGuardStatus.forceUpdate;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final title = isForceUpdate
        ? 'system.force_update_title'.tr()
        : 'system.maintenance_title'.tr();
    final description = (message != null && message!.trim().isNotEmpty)
        ? message!
        : (isForceUpdate
            ? 'system.force_update_message'.tr()
            : 'system.maintenance_message'.tr());
    final actionLabel =
        isForceUpdate ? 'system.update_now'.tr() : 'common.retry'.tr();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isForceUpdate
                        ? Icons.system_update_rounded
                        : Icons.construction_rounded,
                    size: 72,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!isForceUpdate &&
                      supportHotline != null &&
                      supportHotline!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${'system.support_hotline'.tr()}: $supportHotline',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                  if (onPrimaryAction != null) ...[
                    const SizedBox(height: 32),
                    Semantics(
                      identifier: isForceUpdate
                          ? 'force_update_action_button'
                          : 'maintenance_retry_button',
                      child: FilledButton(
                        onPressed: onPrimaryAction,
                        child: Text(actionLabel),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
