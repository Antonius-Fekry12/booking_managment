// lib/features/auth/auth_service.dart

/// Holds the currently logged-in user in memory. The session is not persisted,
/// meaning it will naturally clear when the application is closed.
class AuthService {
  String? _currentUsername;
  String? _currentRole;

  String? get currentUsername => _currentUsername;
  String? get currentRole => _currentRole;
  bool get isLoggedIn => _currentUsername != null;
  bool get isAdmin => _currentRole == 'admin';

  /// Session is in-memory only. This is a no-op on startup.
  Future<void> loadSession() async {
    _currentUsername = null;
    _currentRole = null;
  }

  /// Store login details in-memory for the current application lifecycle
  Future<void> login(String username, String role) async {
    _currentUsername = username;
    _currentRole = role;
  }

  /// Clear the in-memory session
  Future<void> logout() async {
    _currentUsername = null;
    _currentRole = null;
  }
}
