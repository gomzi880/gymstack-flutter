import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserSession {
  final String? authToken;
  final String userName;
  final String userRole;
  final String gymName;
  final int memberId;
  final int trainerId;
  final String? trainerCode;
  final String? shiftName;
  final String? shiftTiming;
  final String? loginIdentifier;
  final String? gymLogoUrl;

  const UserSession({
    this.authToken,
    required this.userName,
    required this.userRole,
    required this.gymName,
    required this.memberId,
    this.trainerId = 0,
    this.trainerCode,
    this.shiftName,
    this.shiftTiming,
    this.loginIdentifier,
    this.gymLogoUrl,
  });

  UserSession copyWith({
    String? authToken,
    String? userName,
    String? userRole,
    String? gymName,
    int? memberId,
    int? trainerId,
    String? trainerCode,
    String? shiftName,
    String? shiftTiming,
    String? loginIdentifier,
    String? gymLogoUrl,
  }) {
    return UserSession(
      authToken: authToken ?? this.authToken,
      userName: userName ?? this.userName,
      userRole: userRole ?? this.userRole,
      gymName: gymName ?? this.gymName,
      memberId: memberId ?? this.memberId,
      trainerId: trainerId ?? this.trainerId,
      trainerCode: trainerCode ?? this.trainerCode,
      shiftName: shiftName ?? this.shiftName,
      shiftTiming: shiftTiming ?? this.shiftTiming,
      loginIdentifier: loginIdentifier ?? this.loginIdentifier,
      gymLogoUrl: gymLogoUrl ?? this.gymLogoUrl,
    );
  }

  bool get isMember => userRole == 'member';
  bool get isTrainer => userRole == 'trainer';
  bool get isLoggedIn =>
      isMember ? memberId > 0 : (authToken != null && authToken!.isNotEmpty);
}

class SessionService {
  SessionService._();
  static final SessionService instance = SessionService._();

  final ValueNotifier<UserSession?> sessionNotifier =
      ValueNotifier<UserSession?>(null);

  static const _kAuthToken = 'gymstack_auth_token';
  static const _kUserName = 'gymstack_user_name';
  static const _kUserRole = 'gymstack_user_role';
  static const _kGymName = 'gymstack_gym_name';
  static const _kMemberId = 'gymstack_member_id';
  static const _kTrainerId = 'gymstack_trainer_id';
  static const _kTrainerCode = 'gymstack_trainer_code';
  static const _kShiftName = 'gymstack_shift_name';
  static const _kShiftTiming = 'gymstack_shift_timing';
  static const _kLoginIdentifier = 'gymstack_login_identifier';
  static const _kGymLogoUrl = 'gymstack_gym_logo_url';

  String? _authToken;
  String? get authToken => _authToken;

  Future<void> saveSession(UserSession session) async {
    _authToken = session.authToken;
    sessionNotifier.value = session;
    final prefs = await SharedPreferences.getInstance();
    if (session.authToken != null) {
      await prefs.setString(_kAuthToken, session.authToken!);
    } else {
      await prefs.remove(_kAuthToken);
    }
    await prefs.setString(_kUserName, session.userName);
    await prefs.setString(_kUserRole, session.userRole);
    await prefs.setString(_kGymName, session.gymName);
    await prefs.setInt(_kMemberId, session.memberId);
    await prefs.setInt(_kTrainerId, session.trainerId);
    if (session.trainerCode != null && session.trainerCode!.isNotEmpty) {
      await prefs.setString(_kTrainerCode, session.trainerCode!);
    } else {
      await prefs.remove(_kTrainerCode);
    }
    if (session.shiftName != null && session.shiftName!.isNotEmpty) {
      await prefs.setString(_kShiftName, session.shiftName!);
    } else {
      await prefs.remove(_kShiftName);
    }
    if (session.shiftTiming != null && session.shiftTiming!.isNotEmpty) {
      await prefs.setString(_kShiftTiming, session.shiftTiming!);
    } else {
      await prefs.remove(_kShiftTiming);
    }
    if (session.loginIdentifier != null &&
        session.loginIdentifier!.isNotEmpty) {
      await prefs.setString(_kLoginIdentifier, session.loginIdentifier!);
    } else {
      await prefs.remove(_kLoginIdentifier);
    }
    if (session.gymLogoUrl != null && session.gymLogoUrl!.isNotEmpty) {
      await prefs.setString(_kGymLogoUrl, session.gymLogoUrl!);
    } else {
      await prefs.remove(_kGymLogoUrl);
    }
  }

  Future<UserSession?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString(_kUserRole);
    if (role == null) return null;

    final token = prefs.getString(_kAuthToken);
    final memberId = prefs.getInt(_kMemberId) ?? 0;
    _authToken = token;

    final session = UserSession(
      authToken: token,
      userName: prefs.getString(_kUserName) ?? 'Gym User',
      userRole: role,
      gymName: prefs.getString(_kGymName) ?? 'Gym Name',
      memberId: memberId,
      trainerId: prefs.getInt(_kTrainerId) ?? 0,
      trainerCode: prefs.getString(_kTrainerCode),
      shiftName: prefs.getString(_kShiftName),
      shiftTiming: prefs.getString(_kShiftTiming),
      loginIdentifier: prefs.getString(_kLoginIdentifier),
      gymLogoUrl: prefs.getString(_kGymLogoUrl),
    );

    if (!session.isLoggedIn) return null;
    sessionNotifier.value = session;
    return session;
  }

  Future<void> clearSession() async {
    _authToken = null;
    sessionNotifier.value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAuthToken);
    await prefs.remove(_kUserName);
    await prefs.remove(_kUserRole);
    await prefs.remove(_kGymName);
    await prefs.remove(_kMemberId);
    await prefs.remove(_kTrainerId);
    await prefs.remove(_kTrainerCode);
    await prefs.remove(_kShiftName);
    await prefs.remove(_kShiftTiming);
    await prefs.remove(_kLoginIdentifier);
    await prefs.remove(_kGymLogoUrl);
  }
}
