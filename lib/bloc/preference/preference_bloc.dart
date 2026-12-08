import 'package:adam/data/repositories/preference_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class PreferenceEvent {}

class LoadPreferencesEvent extends PreferenceEvent {}

class SavePreferencesEvent extends PreferenceEvent {
  final String mealTime;
  final Set<String> subCategories;

  SavePreferencesEvent({required this.mealTime, required this.subCategories});
}

abstract class PreferenceState {}

class PreferenceInitial extends PreferenceState {}

class PreferenceLoading extends PreferenceState {}

class PreferenceLoaded extends PreferenceState {
  final Map<String, List<dynamic>> options;
  final List<dynamic> selected;

  PreferenceLoaded({required this.options, required this.selected});
}

class PreferenceSaving extends PreferenceState {}

class PreferenceSaved extends PreferenceState {}

class PreferenceFailure extends PreferenceState {
  final String message;

  PreferenceFailure(this.message);
}

class PreferenceBloc extends Bloc<PreferenceEvent, PreferenceState> {
  final PreferenceRepository repository;

  static const List<String> _categories = [
    'breakfast',
    'beverage',
    'side_dish_breakfast',
    'lunch',
    'side_dish_lunch',
    'dinner',
    'side_dish_dinner',
    'snacks',
  ];

  final Set<String> _saved = {};

  PreferenceBloc({required this.repository}) : super(PreferenceInitial()) {
    on<LoadPreferencesEvent>((event, emit) async {
      emit(PreferenceLoading());
      try {
        final results = await Future.wait<List<dynamic>>([
          ..._categories.map((c) => repository.getOptions(c)),
          repository.getSelected(),
        ]);

        final options = <String, List<dynamic>>{
          for (var i = 0; i < _categories.length; i++)
            _categories[i]: results[i],
        };
        final selected = results.last;

        _saved.clear();
        for (final row in selected) {
          if (row['reaction'] == 'liked') {
            _saved.add("${row['meal_time']}|${row['sub_category']}");
          }
        }

        emit(PreferenceLoaded(options: options, selected: selected));
      } catch (e) {
        emit(PreferenceFailure(e.toString()));
      }
    });

    on<SavePreferencesEvent>((event, emit) async {
      emit(PreferenceSaving());
      try {
        final newCodes = event.subCategories
            .where((c) => !_saved.contains("${event.mealTime}|$c"))
            .toList();

        if (newCodes.isNotEmpty) {
          await repository.addPreferencesBulk(
            mealTime: event.mealTime,
            subCategories: newCodes,
          );
          _saved.addAll(newCodes.map((c) => "${event.mealTime}|$c"));
        }

        emit(PreferenceSaved());
      } catch (e) {
        emit(PreferenceFailure(e.toString()));
      }
    });
  }
}
