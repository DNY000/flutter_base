import 'package:base_project/core/network/network_info.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockConnectivity extends Mock implements Connectivity {}

void main() {
  late NetworkInfoImpl networkInfo;
  late MockConnectivity mockConnectivity;

  setUp(() {
    mockConnectivity = MockConnectivity();
    networkInfo = NetworkInfoImpl(connectivity: mockConnectivity);
  });

  group('NetworkInfoImpl Tests', () {
    test('isConnected trả về true khi có kết nối Wifi', () async {
      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.wifi]);

      final result = await networkInfo.isConnected;
      expect(result, isTrue);
      verify(() => mockConnectivity.checkConnectivity()).called(1);
    });

    test('isConnected trả về true khi có kết nối Mobile data', () async {
      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.mobile]);

      final result = await networkInfo.isConnected;
      expect(result, isTrue);
    });

    test('isConnected trả về false khi kết quả là ConnectivityResult.none',
        () async {
      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.none]);

      final result = await networkInfo.isConnected;
      expect(result, isFalse);
    });

    test('isConnected trả về false khi danh sách kết nối rỗng (Empty)',
        () async {
      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => <ConnectivityResult>[]);

      final result = await networkInfo.isConnected;
      expect(result, isFalse);
    });

    test('onConnectivityChanged phát ra luồng sự kiện thay đổi mạng', () async {
      final streamController = Stream<List<ConnectivityResult>>.fromIterable([
        [ConnectivityResult.wifi],
        [ConnectivityResult.none],
      ]);
      when(() => mockConnectivity.onConnectivityChanged)
          .thenAnswer((_) => streamController);

      expect(
        networkInfo.onConnectivityChanged,
        emitsInOrder([
          [ConnectivityResult.wifi],
          [ConnectivityResult.none],
        ]),
      );
    });
  });
}
