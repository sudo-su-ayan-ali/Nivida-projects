import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/business_model.dart';
import '../../domain/repositories/merchant_repository.dart';
import '../../data/repositories/merchant_repository_impl.dart';

class MerchantFilterState {
  final String selectedTown;
  final String selectedCategory;
  final bool isLoading;
  final List<BusinessModel> businesses;
  final String? errorMessage;

  const MerchantFilterState({
    this.selectedTown = 'all',
    this.selectedCategory = 'all',
    this.isLoading = false,
    this.businesses = const [],
    this.errorMessage,
  });

  MerchantFilterState copyWith({
    String? selectedTown,
    String? selectedCategory,
    bool? isLoading,
    List<BusinessModel>? businesses,
    String? errorMessage,
  }) {
    return MerchantFilterState(
      selectedTown: selectedTown ?? this.selectedTown,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      isLoading: isLoading ?? this.isLoading,
      businesses: businesses ?? this.businesses,
      errorMessage: errorMessage,
    );
  }
}

final merchantControllerProvider =
    NotifierProvider<MerchantController, MerchantFilterState>(
  MerchantController.new,
);

class MerchantController extends Notifier<MerchantFilterState> {
  late final MerchantRepository _repository;

  @override
  MerchantFilterState build() {
    _repository = ref.watch(merchantRepositoryProvider);
    Future.microtask(() => loadBusinesses());
    return const MerchantFilterState(isLoading: true);
  }

  Future<void> loadBusinesses() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _repository.getBusinesses(
        town: state.selectedTown,
        category: state.selectedCategory,
      );
      state = state.copyWith(isLoading: false, businesses: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void setTown(String town) {
    state = state.copyWith(selectedTown: town);
    loadBusinesses();
  }

  void setCategory(String category) {
    state = state.copyWith(selectedCategory: category);
    loadBusinesses();
  }
}
