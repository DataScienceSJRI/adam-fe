import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:adam/data/models/outside_food_model.dart';
import 'package:adam/data/repositories/outside_food_repository.dart';

abstract class OutsideFoodEvent {}

class FetchOutsideFoodsEvent extends OutsideFoodEvent {}

class AddOutsideFoodEvent extends OutsideFoodEvent {
  final String date;
  final String mealSlot;
  final int quantity;
  final List<String> recipeCodes;

  AddOutsideFoodEvent({
    required this.date,
    required this.mealSlot,
    required this.quantity,
    required this.recipeCodes,
  });
}

abstract class OutsideFoodState {}

class OutsideFoodInitial extends OutsideFoodState {}

class OutsideFoodLoading extends OutsideFoodState {}

class OutsideFoodSuccess extends OutsideFoodState {
  final List<OutsideFoodModel> foods;

  OutsideFoodSuccess(this.foods);
}

class OutsideFoodFailure extends OutsideFoodState {
  final String message;

  OutsideFoodFailure(this.message);
}

class AddOutsideFoodLoading extends OutsideFoodState {}

class AddOutsideFoodSuccess extends OutsideFoodState {
  final dynamic response;

  AddOutsideFoodSuccess(this.response);
}

class AddOutsideFoodFailure extends OutsideFoodState {
  final String message;

  AddOutsideFoodFailure(this.message);
}

class OutsideFoodBloc extends Bloc<OutsideFoodEvent, OutsideFoodState> {
  final OutsideFoodRepository repository;

  OutsideFoodBloc({required this.repository}) : super(OutsideFoodInitial()) {
    on<FetchOutsideFoodsEvent>(_onFetchOutsideFoods);
    on<AddOutsideFoodEvent>(_onAddOutsideFood);
  }

  Future<void> _onFetchOutsideFoods(
    FetchOutsideFoodsEvent event,
    Emitter<OutsideFoodState> emit,
  ) async {
    emit(OutsideFoodLoading());

    try {
      final foods = await repository.fetchOutsideFoods();

      emit(OutsideFoodSuccess(foods));
    } catch (e) {
      emit(OutsideFoodFailure(e.toString()));
    }
  }

  Future<void> _onAddOutsideFood(
    AddOutsideFoodEvent event,
    Emitter<OutsideFoodState> emit,
  ) async {
    if (event.date.trim().isEmpty) {
      emit(AddOutsideFoodFailure('Please select a date.'));
      return;
    }

    if (event.mealSlot.trim().isEmpty) {
      emit(AddOutsideFoodFailure('Please select a meal slot.'));
      return;
    }

    if (event.quantity < 1) {
      emit(AddOutsideFoodFailure('Quantity must be at least 1.'));
      return;
    }

    if (event.recipeCodes.isEmpty) {
      emit(AddOutsideFoodFailure('Recipe code is missing.'));
      return;
    }

    emit(AddOutsideFoodLoading());

    try {
      final response = await repository.addOutsideFood(
        date: event.date,
        mealSlot: event.mealSlot,
        quantity: event.quantity,
        recipeCodes: event.recipeCodes,
      );

      emit(AddOutsideFoodSuccess(response));
    } catch (e) {
      emit(AddOutsideFoodFailure(e.toString()));
    }
  }
}
