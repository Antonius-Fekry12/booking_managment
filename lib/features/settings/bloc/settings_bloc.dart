import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../database/app_database.dart';
import '../../../core/di/service_locator.dart';

// ── Events ───────────────────────────────────────────────────────────────────
abstract class SettingsEvent extends Equatable {
  const SettingsEvent();
  @override
  List<Object> get props => [];
}

class LoadSettings extends SettingsEvent {}

class SaveSettings extends SettingsEvent {
  final String studioName;
  final bool allowDuplicateBookings;
  final String currency;
  final bool reminder2Days;
  final bool reminder1Day;
  final String ownerName;
  final String phoneNumber;
  final String email;
  final String address;
  final String logoPath;
  final String facebookPage;
  final String instagramAccount;

  const SaveSettings({
    required this.studioName,
    required this.allowDuplicateBookings,
    required this.currency,
    required this.reminder2Days,
    required this.reminder1Day,
    required this.ownerName,
    required this.phoneNumber,
    required this.email,
    required this.address,
    required this.logoPath,
    this.facebookPage = '',
    this.instagramAccount = '',
  });

  @override
  List<Object> get props => [
        studioName,
        allowDuplicateBookings,
        currency,
        reminder2Days,
        reminder1Day,
        ownerName,
        phoneNumber,
        email,
        address,
        logoPath,
        facebookPage,
        instagramAccount,
      ];
}

// ── State ────────────────────────────────────────────────────────────────────
enum SettingsStatus { initial, loading, success, failure }

class SettingsState extends Equatable {
  final SettingsStatus status;
  final String studioName;
  final bool allowDuplicateBookings;
  final String currency;
  final bool reminder2Days;
  final bool reminder1Day;
  final String ownerName;
  final String phoneNumber;
  final String email;
  final String address;
  final String logoPath;
  final String facebookPage;
  final String instagramAccount;
  final String? errorMessage;

  const SettingsState({
    this.status = SettingsStatus.initial,
    this.studioName = 'Tomas Gallery',
    this.allowDuplicateBookings = false,
    this.currency = 'ج.م',
    this.reminder2Days = true,
    this.reminder1Day = true,
    this.ownerName = '',
    this.phoneNumber = '',
    this.email = '',
    this.address = '',
    this.logoPath = '',
    this.facebookPage = '',
    this.instagramAccount = '',
    this.errorMessage,
  });

  SettingsState copyWith({
    SettingsStatus? status,
    String? studioName,
    bool? allowDuplicateBookings,
    String? currency,
    bool? reminder2Days,
    bool? reminder1Day,
    String? ownerName,
    String? phoneNumber,
    String? email,
    String? address,
    String? logoPath,
    String? facebookPage,
    String? instagramAccount,
    String? errorMessage,
  }) {
    return SettingsState(
      status: status ?? this.status,
      studioName: studioName ?? this.studioName,
      allowDuplicateBookings: allowDuplicateBookings ?? this.allowDuplicateBookings,
      currency: currency ?? this.currency,
      reminder2Days: reminder2Days ?? this.reminder2Days,
      reminder1Day: reminder1Day ?? this.reminder1Day,
      ownerName: ownerName ?? this.ownerName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      address: address ?? this.address,
      logoPath: logoPath ?? this.logoPath,
      facebookPage: facebookPage ?? this.facebookPage,
      instagramAccount: instagramAccount ?? this.instagramAccount,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        studioName,
        allowDuplicateBookings,
        currency,
        reminder2Days,
        reminder1Day,
        ownerName,
        phoneNumber,
        email,
        address,
        logoPath,
        facebookPage,
        instagramAccount,
        errorMessage,
      ];
}

// ── BLoC ──────────────────────────────────────────────────────────────────────
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final AppDatabase _db = sl<AppDatabase>();

  SettingsBloc() : super(const SettingsState()) {
    on<LoadSettings>(_onLoadSettings);
    on<SaveSettings>(_onSaveSettings);
  }

  Future<void> _onLoadSettings(
    LoadSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(status: SettingsStatus.loading));
    try {
      final studioName = await _db.getSetting('studio_name');
      final allowDup = await _db.getSetting('allow_duplicate_bookings');
      final currency = await _db.getSetting('currency');
      final reminder2 = await _db.getSetting('reminder_2days');
      final reminder1 = await _db.getSetting('reminder_1day');
      final owner = await _db.getSetting('owner_name');
      final phone = await _db.getSetting('phone_number');
      final email = await _db.getSetting('email');
      final address = await _db.getSetting('address');
      final logo = await _db.getSetting('logo_path');
      final facebook = await _db.getSetting('facebook_page');
      final instagram = await _db.getSetting('instagram_account');

      emit(state.copyWith(
        status: SettingsStatus.success,
        studioName: studioName ?? 'Tomas Gallery',
        allowDuplicateBookings: allowDup == 'true',
        currency: currency ?? 'ج.م',
        reminder2Days: reminder2 != 'false',
        reminder1Day: reminder1 != 'false',
        ownerName: owner ?? '',
        phoneNumber: phone ?? '',
        email: email ?? '',
        address: address ?? '',
        logoPath: logo ?? '',
        facebookPage: facebook ?? '',
        instagramAccount: instagram ?? '',
      ));
    } catch (e) {
      emit(state.copyWith(
        status: SettingsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onSaveSettings(
    SaveSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(status: SettingsStatus.loading));
    try {
      await _db.setSetting('studio_name', event.studioName);
      await _db.setSetting('allow_duplicate_bookings', event.allowDuplicateBookings.toString());
      await _db.setSetting('currency', event.currency);
      await _db.setSetting('reminder_2days', event.reminder2Days.toString());
      await _db.setSetting('reminder_1day', event.reminder1Day.toString());
      await _db.setSetting('owner_name', event.ownerName);
      await _db.setSetting('phone_number', event.phoneNumber);
      await _db.setSetting('email', event.email);
      await _db.setSetting('address', event.address);
      await _db.setSetting('logo_path', event.logoPath);
      await _db.setSetting('facebook_page', event.facebookPage);
      await _db.setSetting('instagram_account', event.instagramAccount);

      emit(state.copyWith(
        status: SettingsStatus.success,
        studioName: event.studioName,
        allowDuplicateBookings: event.allowDuplicateBookings,
        currency: event.currency,
        reminder2Days: event.reminder2Days,
        reminder1Day: event.reminder1Day,
        ownerName: event.ownerName,
        phoneNumber: event.phoneNumber,
        email: event.email,
        address: event.address,
        logoPath: event.logoPath,
        facebookPage: event.facebookPage,
        instagramAccount: event.instagramAccount,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: SettingsStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }
}
