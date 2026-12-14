import 'package:base_project/core/services/app_review_service.dart';
import 'package:base_project/core/storage/local_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockInAppReview extends Mock implements InAppReview {}

void main() {
  group('AppReviewServiceImpl', () {
    late LocalStorageImpl localStorage;
    late _MockInAppReview mockInAppReview;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      localStorage = LocalStorageImpl(prefs: prefs);
      mockInAppReview = _MockInAppReview();
    });

    test('gọi requestReview lần đầu và tôn trọng cooldown ở lần gọi kế tiếp',
        () async {
      final now = DateTime(2026, 6, 1);
      when(() => mockInAppReview.isAvailable()).thenAnswer((_) async => true);
      when(() => mockInAppReview.requestReview()).thenAnswer((_) async {});

      final service = AppReviewServiceImpl(
        localStorage: localStorage,
        inAppReview: mockInAppReview,
        now: () => now,
      );

      final first = await service.requestReviewIfEligible();
      final secondWithinCooldown = await service.requestReviewIfEligible();

      expect(first, isTrue);
      expect(secondWithinCooldown, isFalse);
      verify(() => mockInAppReview.requestReview()).called(1);
    });

    test('trả về false an toàn khi thiết bị không hỗ trợ in-app review',
        () async {
      when(() => mockInAppReview.isAvailable()).thenAnswer((_) async => false);

      final service = AppReviewServiceImpl(
        localStorage: localStorage,
        inAppReview: mockInAppReview,
      );

      final result = await service.requestReviewIfEligible();
      expect(result, isFalse);
      verifyNever(() => mockInAppReview.requestReview());
    });
  });
}
