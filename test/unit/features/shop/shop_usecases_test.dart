import 'package:base_project/core/network/errors/failures.dart';
import 'package:base_project/features/shop/domain/entities/product_entity.dart';
import 'package:base_project/features/shop/domain/usecases/shop_usecases.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_helper.dart';

void main() {
  late MockProductRepository mockRepository;
  late GetProductsUseCase getProductsUseCase;
  late GetProductDetailUseCase getProductDetailUseCase;
  late SearchProductsUseCase searchProductsUseCase;
  late GetCategoriesUseCase getCategoriesUseCase;

  const testProduct = ProductEntity(
    id: 1,
    title: 'Test Product',
    description: 'Test Description',
    category: 'beauty',
    price: 100.0,
    discountPercentage: 10,
    rating: 4.5,
    stock: 20,
    brand: 'TestBrand',
    thumbnail: 'https://example.com/thumbnail.jpg',
    images: ['https://example.com/1.jpg'],
  );

  setUp(() {
    mockRepository = MockProductRepository();
    getProductsUseCase = GetProductsUseCase(mockRepository);
    getProductDetailUseCase = GetProductDetailUseCase(mockRepository);
    searchProductsUseCase = SearchProductsUseCase(mockRepository);
    getCategoriesUseCase = GetCategoriesUseCase(mockRepository);
  });

  group('Shop UseCases Tests', () {
    test('GetProductsUseCase gọi getProducts từ Repository thành công',
        () async {
      when(() => mockRepository.getProducts(
                limit: any(named: 'limit'),
                skip: any(named: 'skip'),
                category: any(named: 'category'),
                forceRefresh: any(named: 'forceRefresh'),
              ))
          .thenAnswer((_) async =>
              const Right<Failure, List<ProductEntity>>([testProduct]));

      final result = await getProductsUseCase(limit: 20, skip: 0);

      expect(result, const Right<Failure, List<ProductEntity>>([testProduct]));
      verify(() => mockRepository.getProducts(
            limit: 20,
            skip: 0,
            category: null,
            forceRefresh: false,
          )).called(1);
    });

    test('GetProductDetailUseCase gọi getProductDetail từ Repository',
        () async {
      when(() => mockRepository.getProductDetail(
                1,
                forceRefresh: any(named: 'forceRefresh'),
              ))
          .thenAnswer(
              (_) async => const Right<Failure, ProductEntity>(testProduct));

      final result = await getProductDetailUseCase(1);

      expect(result, const Right<Failure, ProductEntity>(testProduct));
      verify(() => mockRepository.getProductDetail(1, forceRefresh: false))
          .called(1);
    });

    test('SearchProductsUseCase gọi searchProducts từ Repository', () async {
      when(() => mockRepository.searchProducts(
                'phone',
                forceRefresh: any(named: 'forceRefresh'),
              ))
          .thenAnswer((_) async =>
              const Right<Failure, List<ProductEntity>>([testProduct]));

      final result = await searchProductsUseCase('phone');

      expect(result, const Right<Failure, List<ProductEntity>>([testProduct]));
      verify(() => mockRepository.searchProducts('phone', forceRefresh: false))
          .called(1);
    });

    test('GetCategoriesUseCase gọi getCategories từ Repository', () async {
      when(() => mockRepository.getCategories(
                forceRefresh: any(named: 'forceRefresh'),
              ))
          .thenAnswer((_) async =>
              const Right<Failure, List<String>>(['beauty', 'fragrances']));

      final result = await getCategoriesUseCase();

      expect(
          result, const Right<Failure, List<String>>(['beauty', 'fragrances']));
      verify(() => mockRepository.getCategories(forceRefresh: false)).called(1);
    });

    test('UseCases trả về Failure tương ứng khi Repository thất bại', () async {
      const failure = ServerFailure(message: 'Lỗi server');
      when(() => mockRepository.getProducts(
                limit: any(named: 'limit'),
                skip: any(named: 'skip'),
                category: any(named: 'category'),
                forceRefresh: any(named: 'forceRefresh'),
              ))
          .thenAnswer(
              (_) async => const Left<Failure, List<ProductEntity>>(failure));

      final result = await getProductsUseCase();

      expect(result, const Left<Failure, List<ProductEntity>>(failure));
    });
  });
}
