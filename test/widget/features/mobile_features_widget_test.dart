import 'package:base_project/app/cubit/app_settings_cubit.dart';
import 'package:base_project/core/services/app_review_service.dart';
import 'package:base_project/core/services/biometric_service.dart';
import 'package:base_project/core/services/device_info_service.dart';
import 'package:base_project/core/storage/local_storage.dart';
import 'package:base_project/features/auth/auth.dart';
import 'package:base_project/features/onboarding/onboarding.dart';
import 'package:base_project/features/settings/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/mock_helper.dart';

class _StubBiometricService implements IBiometricService {
  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = true,
  }) async =>
      true;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async =>
      const [BiometricType.fingerprint];

  @override
  Future<bool> isBiometricAvailable() async => true;
}

class _StubDeviceInfoService implements IDeviceInfoService {
  @override
  Future<AppDeviceMetadata> getMetadata() async => const AppDeviceMetadata(
        appName: 'Base Project',
        packageName: 'com.example.base_project',
        appVersion: '1.2.3',
        buildNumber: '45',
        platform: 'android',
        osVersion: 'Android 15',
        deviceModel: 'Pixel 9',
      );
}

class _StubAppReviewService implements IAppReviewService {
  bool openedStore = false;

  @override
  Future<void> openStoreListing({String? appStoreId}) async {
    openedStore = true;
  }

  @override
  Future<bool> requestReviewIfEligible({
    Duration cooldown = const Duration(days: 30),
  }) async =>
      true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initTranslations);
  group('OnboardingPage Widget Test', () {
    testWidgets('bấm Skip đánh dấu isFirstInstall = false và gọi onCompleted',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageImpl(prefs: prefs);
      var completed = false;

      expect(storage.isFirstInstall(), isTrue);

      await tester.pumpWidget(
        localizedApp(
          home: OnboardingPage(
            localStorage: storage,
            onCompleted: () => completed = true,
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      expect(completed, isTrue);
      expect(storage.isFirstInstall(), isFalse);
    });
  });

  group('SettingsPage Widget Test', () {
    testWidgets(
        'hiển thị phiên bản app, đổi ThemeMode và xác nhận xóa tài khoản',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageImpl(prefs: prefs);
      final settingsCubit = AppSettingsCubit(localStorage: storage);
      addTearDown(settingsCubit.close);

      final mockAuthBloc = MockAuthBloc();
      when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => mockAuthBloc.state).thenReturn(const AuthState());

      final reviewStub = _StubAppReviewService();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AppSettingsCubit>.value(value: settingsCubit),
            BlocProvider<AuthBloc>.value(value: mockAuthBloc),
          ],
          child: localizedApp(
            home: SettingsPage(
              localStorage: storage,
              biometricService: _StubBiometricService(),
              deviceInfoService: _StubDeviceInfoService(),
              appReviewService: reviewStub,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1.2.3+45'), findsOneWidget);

      // Chuyển sang Dark Mode
      await tester.tap(find.byIcon(Icons.dark_mode_outlined));
      await tester.pumpAndSettle();
      expect(settingsCubit.state.themeMode, ThemeMode.dark);

      // Mở dialog xác nhận xóa tài khoản và xác nhận
      final deleteFinder = find.byIcon(Icons.delete_forever_rounded);
      await tester.scrollUntilVisible(
        deleteFinder,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(deleteFinder);
      await tester.pumpAndSettle();
      await tester.tap(deleteFinder);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      verify(() => mockAuthBloc.add(AuthDeleteAccountRequested())).called(1);
    });
  });
}
