/*
 * ==============================================================================
 * [ShopBloc] - Quản Lý Luồng Dữ Liệu Cửa Hàng (BLoC 9)
 * ==============================================================================
 */

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/shop_usecases.dart';
import 'shop_event.dart';
import 'shop_state.dart';

class ShopBloc extends Bloc<ShopEvent, ShopState> {
  final GetProductsUseCase _getProductsUseCase;
  final GetProductDetailUseCase _getProductDetailUseCase;
  final SearchProductsUseCase _searchProductsUseCase;
  final GetCategoriesUseCase _getCategoriesUseCase;

  ShopBloc({
    required GetProductsUseCase getProductsUseCase,
    required GetProductDetailUseCase getProductDetailUseCase,
    required SearchProductsUseCase searchProductsUseCase,
    required GetCategoriesUseCase getCategoriesUseCase,
  })  : _getProductsUseCase = getProductsUseCase,
        _getProductDetailUseCase = getProductDetailUseCase,
        _searchProductsUseCase = searchProductsUseCase,
        _getCategoriesUseCase = getCategoriesUseCase,
        super(const ShopState()) {
    on<ShopFetchProductsRequested>(_onFetchProducts);
    on<ShopCategorySelected>(_onCategorySelected);
    on<ShopSearchQueryChanged>(_onSearchQueryChanged);
    on<ShopProductDetailRequested>(_onProductDetailRequested);
    on<ShopLoadMoreProductsRequested>(_onLoadMoreProducts);
  }

  // Only the latest catalog request may replace or append results.
  int _revision = 0;

  Future<void> _onFetchProducts(
    ShopFetchProductsRequested event,
    Emitter<ShopState> emit,
  ) async {
    final revision = ++_revision;
    final category = event.category ?? state.selectedCategory;
    final query = state.searchQuery;
    emit(state.copyWith(
      status: ShopStatus.loading,
      selectedCategory: category,
      hasReachedMax: false,
      isLoadingMore: false,
    ));
    try {
      if (query.isEmpty &&
          (state.categories.length <= 1 || event.forceRefresh)) {
        final categories =
            await _getCategoriesUseCase(forceRefresh: event.forceRefresh);
        if (revision != _revision) return;
        categories.fold(
          (_) => null,
          (cats) => emit(state.copyWith(categories: {'All', ...cats}.toList())),
        );
      }

      final result = query.isEmpty
          ? await _getProductsUseCase(
              limit: 20,
              skip: 0,
              category: category == 'All' ? null : category,
              forceRefresh: event.forceRefresh,
            )
          : await _searchProductsUseCase(query,
              forceRefresh: event.forceRefresh);
      if (revision != _revision) return;
      result.fold(
        (failure) => emit(state.copyWith(
            status: ShopStatus.failure, errorMessage: failure.message)),
        (products) => emit(state.copyWith(
          status: ShopStatus.success,
          products: products,
          hasReachedMax: query.isNotEmpty || products.length < 20,
        )),
      );
    } finally {
      final completer = event.completer;
      if (completer != null && !completer.isCompleted) completer.complete();
    }
  }

  Future<void> _onLoadMoreProducts(
    ShopLoadMoreProductsRequested event,
    Emitter<ShopState> emit,
  ) async {
    if (state.hasReachedMax ||
        state.isLoadingMore ||
        state.status != ShopStatus.success ||
        state.searchQuery.isNotEmpty) {
      return;
    }

    final revision = _revision;
    emit(state.copyWith(isLoadingMore: true));

    final categoryFilter =
        state.selectedCategory != 'All' ? state.selectedCategory : null;
    final skip = state.products.length;
    const limit = 20;

    final result = await _getProductsUseCase(
      limit: limit,
      skip: skip,
      category: categoryFilter,
    );

    if (revision != _revision) return;
    result.fold(
      (failure) => emit(state.copyWith(isLoadingMore: false)),
      (newProducts) {
        if (newProducts.isEmpty) {
          emit(state.copyWith(
            hasReachedMax: true,
            isLoadingMore: false,
          ));
        } else {
          emit(state.copyWith(
            products: [...state.products, ...newProducts],
            hasReachedMax: newProducts.length < limit,
            isLoadingMore: false,
          ));
        }
      },
    );
  }

  Future<void> _onCategorySelected(
    ShopCategorySelected event,
    Emitter<ShopState> emit,
  ) async {
    emit(state.copyWith(
        selectedCategory: event.category, searchQuery: '', products: const []));
    await _onFetchProducts(
        ShopFetchProductsRequested(category: event.category), emit);
  }

  Future<void> _onSearchQueryChanged(
    ShopSearchQueryChanged event,
    Emitter<ShopState> emit,
  ) async {
    final query = event.query.trim();
    emit(state.copyWith(searchQuery: query, products: const []));

    await _onFetchProducts(const ShopFetchProductsRequested(), emit);
  }

  Future<void> _onProductDetailRequested(
    ShopProductDetailRequested event,
    Emitter<ShopState> emit,
  ) async {
    emit(state.copyWith(status: ShopStatus.loading));
    final result = await _getProductDetailUseCase(event.productId);
    result.fold(
      (failure) => emit(state.copyWith(
        status: ShopStatus.failure,
        errorMessage: failure.message,
      )),
      (product) => emit(state.copyWith(
        status: ShopStatus.success,
        selectedProduct: product,
      )),
    );
  }
}
