/*
 * ==============================================================================
 * [AppReviewService] - Yêu Cầu Đánh Giá Ứng Dụng Trên App Store / Google Play
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Bọc `in_app_review` kèm cơ chế chống làm phiền (cooldown mặc định 30 ngày)
 *   lưu trữ trong `ILocalStorage`.
 *
 * 🇬🇧 ENGLISH:
 * - Rate-limited wrapper over `in_app_review` using `ILocalStorage` cooldown tracking.
 * ==============================================================================
 */

import 'package:in_app_review/in_app_review.dart';

import '../config/app_config.dart';
import '../storage/local_storage.dart';
import '../utils/logger.dart';

abstract class IAppReviewService {
  Future<bool> requestReviewIfEligible(
      {Duration cooldown = const Duration(days: 30)});
  Future<void> openStoreListing({String? appStoreId});
}

class AppReviewServiceImpl implements IAppReviewService {
  static const String _keyLastReviewPromptMs = 'LAST_REVIEW_PROMPT_MS';

  final ILocalStorage _localStorage;
  final InAppReview _inAppReview;
  final DateTime Function() _now;

  AppReviewServiceImpl({
    required ILocalStorage localStorage,
    InAppReview? inAppReview,
    DateTime Function()? now,
  })  : _localStorage = localStorage,
        _inAppReview = inAppReview ?? InAppReview.instance,
        _now = now ?? DateTime.now;

  @override
  Future<bool> requestReviewIfEligible({
    Duration cooldown = const Duration(days: 30),
  }) async {
    final nowMs = _now().millisecondsSinceEpoch;
    final lastPromptMs = _localStorage.getInt(_keyLastReviewPromptMs);

    if (lastPromptMs != null &&
        (nowMs - lastPromptMs) < cooldown.inMilliseconds) {
      return false;
    }

    try {
      final isAvailable = await _inAppReview.isAvailable();
      if (!isAvailable) return false;

      await _inAppReview.requestReview();
      await _localStorage.setInt(_keyLastReviewPromptMs, nowMs);
      return true;
    } catch (e) {
      AppLogger.w('Không thể mở hộp thoại đánh giá ứng dụng: $e',
          tag: 'REVIEW');
      return false;
    }
  }

  @override
  Future<void> openStoreListing({String? appStoreId}) async {
    try {
      await _inAppReview.openStoreListing(
          appStoreId: appStoreId ??
              (AppConfig.appStoreId.isEmpty ? null : AppConfig.appStoreId));
    } catch (e) {
      AppLogger.w('Không thể mở trang cửa hàng ứng dụng: $e', tag: 'REVIEW');
    }
  }
}
