/*
 * ==============================================================================
 * [RemoteConfigService] - Dịch Vụ Tải Cấu Hình Firebase Remote Config Đổ Vào AppConfig
 * ==============================================================================
 */

import 'dart:async';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import '../config/app_config.dart';
import '../utils/logger.dart';

abstract class IRemoteConfigService {
  Stream<void> get changes;
  Future<void> initialize();
  Future<void> dispose();
  Future<bool> fetchAndActivate();
}

class RemoteConfigServiceImpl implements IRemoteConfigService {
  final FirebaseRemoteConfig? _remoteConfig;
  final bool isDebug;
  final _changes = StreamController<void>.broadcast();
  StreamSubscription<RemoteConfigUpdate>? _subscription;
  @override
  Stream<void> get changes => _changes.stream;

  void _apply() {
    if (_changes.isClosed) return;
    AppConfig.updateFromFirebase(_instance);
    _changes.add(null);
  }

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _changes.close();
  }

  RemoteConfigServiceImpl({
    FirebaseRemoteConfig? remoteConfig,
    this.isDebug = false,
  }) : _remoteConfig = remoteConfig;

  FirebaseRemoteConfig get _instance =>
      _remoteConfig ?? FirebaseRemoteConfig.instance;

  @override
  Future<void> initialize() async {
    try {
      AppLogger.info('⚙️ [REMOTE CONFIG] Khởi tạo Firebase Remote Config.');

      // 1. Cấu hình thời gian fetch cache
      await _instance.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval:
              isDebug ? Duration.zero : const Duration(hours: 1),
        ),
      );

      // 2. Gán giá trị mặc định từ AppConfig.instance
      await _instance.setDefaults(AppConfig.instance.toDefaultsMap());

      // Read the last activated values without a network round trip.
      await _instance.ensureInitialized();
      _apply();
      await _subscription?.cancel();
      _subscription = _instance.onConfigUpdated.listen((_) async {
        try {
          await _instance.activate();
          _apply();
        } catch (error) {
          AppLogger.error('Remote Config activation: $error');
        }
      },
          onError: (Object error) =>
              AppLogger.error('Remote Config stream: $error'));
    } catch (e) {
      AppLogger.error('⚙️ [REMOTE CONFIG] Lỗi khởi tạo Remote Config: $e');
    }
  }

  @override
  Future<bool> fetchAndActivate() async {
    try {
      final updated = await _instance.fetchAndActivate();
      _apply();
      AppLogger.info(
          '⚙️ [REMOTE CONFIG] Đã cập nhật data Firebase vào AppConfig.instance.');
      return updated;
    } catch (e) {
      AppLogger.error('⚙️ [REMOTE CONFIG] Lỗi fetchAndActivate: $e');
      return false;
    }
  }
}
