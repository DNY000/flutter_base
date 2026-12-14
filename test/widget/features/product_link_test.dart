import 'package:base_project/features/shop/shop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/mock_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initTranslations);

  testWidgets(
      'a failed product link retries the requested ID without showing sample data',
      (tester) async {
    final bloc = MockShopBloc();
    when(() => bloc.state)
        .thenReturn(const ShopState(status: ShopStatus.failure));
    when(() => bloc.stream).thenAnswer((_) => const Stream.empty());
    await tester.pumpWidget(localizedApp(
        home: BlocProvider<ShopBloc>.value(
      value: bloc,
      child: const ProductDetailLoader(id: 42),
    )));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsNothing);
    expect(find.text('Không thể tải sản phẩm'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    verify(() => bloc.add(const ShopProductDetailRequested(42))).called(1);
  });
}
