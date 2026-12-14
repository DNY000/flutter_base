/*
 * ==============================================================================
 * [DeepLinkService] - Quản Lý Deep Links, App Links & Universal Links
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Bọc package `app_links` để lắng nghe cả Cold Start (getInitialLink) và Warm Start (uriLinkStream).
 * - Bảo mật Zero Trust: Mọi URI bên ngoài đều đi qua [DeepLinkValidator.resolveInternalRoute]
 *   để kiểm tra allowlist route hợp lệ, chống open-redirect và path traversal.
 *
 * 🇬🇧 ENGLISH:
 * - Wraps `app_links` with strict route allowlist validation before navigating.
 * ==============================================================================
 */

import 'dart:async';

import 'package:app_links/app_links.dart';

import '../../app/router/route_names.dart';
import '../utils/logger.dart';

typedef DeepLinkRouteCallback = void Function(String internalRoute);

/// Bộ xác thực URI Deep Link độc lập (thuần Dart, dễ Unit Test).
class DeepLinkValidator {
  DeepLinkValidator._();

  static final RegExp _productDetailPattern =
      RegExp(r'^/shop/product/([1-9][0-9]{0,9})$');

  static const Set<String> _exactAllowedPaths = {
    RouteNames.home,
    RouteNames.shop,
    RouteNames.cart,
    RouteNames.profile,
    RouteNames.settings,
    RouteNames.notifications,
  };

  /// Chuyển đổi [uri] từ OS thành route nội bộ hợp lệ hoặc `null` nếu không tin cậy.
  static String? resolveInternalRoute(Uri? uri) {
    if (uri == null) return null;

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'baseproject') {
      AppLogger.w('Rejected deep link with unsupported scheme: $scheme',
          tag: 'DEEPLINK');
      return null;
    }

    // Chuẩn hóa đường dẫn cho cả Universal Link (https://domain/shop/cart)
    // và Custom Scheme (baseproject://shop/cart -> host='shop', path='/cart')
    final String rawPath;
    if (scheme == 'baseproject' && uri.host.isNotEmpty) {
      rawPath = '/${uri.host}${uri.path}';
    } else {
      rawPath = uri.path;
    }

    // Chặn path traversal hoặc ký tự điều khiển
    if (rawPath.contains('..') ||
        rawPath.contains('//') ||
        rawPath.contains(RegExp(r'[\x00-\x1F<>"]'))) {
      AppLogger.w('Rejected suspicious deep link path: $rawPath',
          tag: 'DEEPLINK');
      return null;
    }

    // Bỏ dấu '/' thừa ở cuối (trừ root '/')
    final normalizedPath = rawPath.length > 1 && rawPath.endsWith('/')
        ? rawPath.substring(0, rawPath.length - 1)
        : rawPath;

    if (_exactAllowedPaths.contains(normalizedPath)) {
      return normalizedPath;
    }

    if (_productDetailPattern.hasMatch(normalizedPath)) {
      return normalizedPath;
    }

    AppLogger.w('Rejected deep link path outside allowlist: $normalizedPath',
        tag: 'DEEPLINK');
    return null;
  }
}

abstract class IDeepLinkService {
  Future<void> initialize({required DeepLinkRouteCallback onRouteResolved});
  Future<void> dispose();
}

class DeepLinkServiceImpl implements IDeepLinkService {
  final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  DeepLinkServiceImpl({AppLinks? appLinks})
      : _appLinks = appLinks ?? AppLinks();

  @override
  Future<void> initialize({
    required DeepLinkRouteCallback onRouteResolved,
  }) async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      _dispatchIfValid(initialUri, onRouteResolved);
    } catch (e) {
      AppLogger.e('Lỗi đọc initial deep link: $e', tag: 'DEEPLINK');
    }

    await _linkSubscription?.cancel();
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) => _dispatchIfValid(uri, onRouteResolved),
      onError: (Object error) {
        AppLogger.e('Lỗi stream deep link: $error', tag: 'DEEPLINK');
      },
    );
  }

  void _dispatchIfValid(Uri? uri, DeepLinkRouteCallback onRouteResolved) {
    final route = DeepLinkValidator.resolveInternalRoute(uri);
    if (route != null) {
      AppLogger.i('Resolved deep link route: $route', tag: 'DEEPLINK');
      onRouteResolved(route);
    }
  }

  @override
  Future<void> dispose() async {
    await _linkSubscription?.cancel();
    _linkSubscription = null;
  }
}
