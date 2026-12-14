import 'package:base_project/core/services/deep_link_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeepLinkValidator', () {
    test('chấp nhận các Universal Links (https) và Custom Scheme hợp lệ', () {
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('https://app.example.com/home'),
        ),
        '/home',
      );
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('https://app.example.com/shop/product/42'),
        ),
        '/shop/product/42',
      );
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('baseproject://shop/cart/'),
        ),
        '/shop/cart',
      );
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('baseproject://shop/product/105'),
        ),
        '/shop/product/105',
      );
    });

    test('trả về null với URI null hoặc đường dẫn ngoài allowlist', () {
      expect(DeepLinkValidator.resolveInternalRoute(null), isNull);
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('https://app.example.com/admin/delete-all'),
        ),
        isNull,
      );
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('https://app.example.com/shop/product/0'),
        ),
        isNull,
      );
    });

    test('từ chối các scheme độc hại, path traversal và injection (Security)',
        () {
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('javascript://alert(1)/home'),
        ),
        isNull,
      );
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('http://app.example.com/home'),
        ),
        isNull,
      );
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('https://app.example.com/shop/../login'),
        ),
        isNull,
      );
      expect(
        DeepLinkValidator.resolveInternalRoute(
          Uri.parse('https://app.example.com/shop/product/<script>'),
        ),
        isNull,
      );
    });
  });
}
