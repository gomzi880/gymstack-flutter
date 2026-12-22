import 'package:shared_preferences/shared_preferences.dart';

class UserSession {
  final String? authToken;
  final String userName;
  final String userRole;
  final String gymName;
  final int memberId;
  final String? loginIdentifier;

  const UserSession({
    this.authToken,
    required this.userName,
    required this.userRole,
    required this.gymName,
    required this.memberId,
    this.loginIdentifier,
  });

  bool get isMember => userRole == 'member';
  bool get isLoggedIn =>
      isMember ? memberId > 0 : (authToken != null && authToken!.isNotEmpty);
}

class SessionService {
  SessionService._();
  static final SessionService instance = SessionService._();

  static const _kAuthToken = 'gymstack_auth_token';
  static const _kUserName = 'gymstack_user_name';
  static const _kUserRole = 'gymstack_user_role';
  static const _kGymName = 'gymstack_gym_name';
  static const _kMemberId = 'gymstack_member_id';
  static const _kLoginIdentifier = 'gymstack_login_identifier';

  String? _authToken;
  String? get authToken => _authToken;

  Future<void> saveSession(UserSession session) async {
    _authToken = session.authToken;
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
    if (session.loginIdentifier != null &&
        session.loginIdentifier!.isNotEmpty) {
      await prefs.setString(_kLoginIdentifier, session.loginIdentifier!);
    } else {
      await prefs.remove(_kLoginIdentifier);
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
      loginIdentifier: prefs.getString(_kLoginIdentifier),
    );

    if (!session.isLoggedIn) return null;
    return session;
  }

  Future<void> clearSession() async {
    _authToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAuthToken);
    await prefs.remove(_kUserName);
    await prefs.remove(_kUserRole);
    await prefs.remove(_kGymName);
    await prefs.remove(_kMemberId);
    await prefs.remove(_kLoginIdentifier);
  }
}
