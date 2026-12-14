/*
 * ==============================================================================
 * [OfflineBanner] - Thanh Thông Báo Mất Kết Nối Mạng Toàn Cục
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Lắng nghe `INetworkInfo.onConnectivityChanged` và hiển thị banner gọn trên đầu
 *   màn hình khi thiết bị mất mạng; tự ẩn khi có kết nối trở lại.
 *
 * 🇬🇧 ENGLISH:
 * - Global connectivity banner displaying an offline notice when network drops.
 * ==============================================================================
 */

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/network/network_info.dart';

class OfflineBanner extends StatefulWidget {
  final INetworkInfo networkInfo;
  final Widget child;

  const OfflineBanner({
    super.key,
    required this.networkInfo,
    required this.child,
  });

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    unawaited(_checkInitialConnectivity());
    _subscription = widget.networkInfo.onConnectivityChanged.listen(
      (results) {
        if (!mounted) return;
        final connected =
            results.isNotEmpty && !results.contains(ConnectivityResult.none);
        if (_isOffline == connected) {
          setState(() => _isOffline = !connected);
        }
      },
    );
  }

  Future<void> _checkInitialConnectivity() async {
    final connected = await widget.networkInfo.isConnected;
    if (!mounted) return;
    if (_isOffline == connected) {
      setState(() => _isOffline = !connected);
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Column(
      children: [
        AnimatedSwitcher(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 200),
          child: _isOffline
              ? Semantics(
                  identifier: 'offline_banner',
                  liveRegion: true,
                  child: Material(
                    color: colorScheme.error,
                    child: SafeArea(
                      bottom: false,
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.wifi_off_rounded,
                                size: 16,
                                color: colorScheme.onError,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'system.offline_banner'.tr(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(color: colorScheme.onError),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}
