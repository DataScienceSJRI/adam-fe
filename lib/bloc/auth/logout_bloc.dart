import 'package:adam/data/repositories/notifications_api.dart';
import 'package:adam/service/token_manager.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/logout_repository.dart';

abstract class LogoutEvent {}

class LogoutRequested extends LogoutEvent {}

abstract class LogoutState {}

class LogoutInitial extends LogoutState {}

class LogoutLoading extends LogoutState {}

class LogoutSuccess extends LogoutState {}

class LogoutFailure extends LogoutState {
  final String message;

  LogoutFailure(this.message);
}

class LogoutBloc extends Bloc<LogoutEvent, LogoutState> {
  final LogoutRepository repository;

  LogoutBloc({required this.repository}) : super(LogoutInitial()) {
    on<LogoutRequested>(_logout);
  }

  Future<void> _logout(LogoutRequested event, Emitter<LogoutState> emit) async {
    emit(LogoutLoading());

    try {
      final currentId = OneSignal.User.pushSubscription.id;
      if (currentId != null) {
        await NotificationApi.unregisterToken(currentId);
      }
    } catch (e) {
      print("⚠️ Unregister push token failed (continuing): $e");
    }

    try {
      await repository.logout();
    } catch (e) {
      print("⚠️ Logout API failed (continuing): $e");
    }

    try {
      await TokenManager().clearSession();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('meal_plan_data');
      await prefs.remove('meal_plan_date');

      print("🧹 PREFS KEYS AFTER LOGOUT: ${prefs.getKeys()}");
    } catch (e) {
      print("❌ LOGOUT CLEAR EXCEPTION ===== $e");
      emit(LogoutFailure(e.toString()));
      return;
    }

    emit(LogoutSuccess());
  }
}
