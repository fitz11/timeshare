// SPDX-License-Identifier: AGPL-3.0-or-later

/// Abstract interface for authentication services.
///
/// This abstraction allows swapping between different auth implementations
/// (Firebase Auth, REST API with OAuth2, etc.) without changing the consuming code.
abstract class AuthService {
  /// The currently authenticated user's ID, or null if not authenticated.
  String? get currentUserId;

  /// The current access token, or null if not authenticated.
  /// Used for Authorization header in API requests.
  String? get accessToken;

  /// Attempt to refresh the access token using the stored refresh token.
  ///
  /// Returns true if a new access token was obtained. Implementations should
  /// be safe to call concurrently — overlapping calls share a single refresh
  /// attempt so a burst of 401s doesn't trigger a refresh storm.
  Future<bool> refreshAccessToken();

  /// Stream of authentication state changes.
  Stream<AuthState> get authStateStream;

  /// Authenticate with email and password.
  /// Returns the user ID on success. Tokens are stored internally.
  Future<String> login(String email, String password);

  /// Create a new account with email, password, and display name.
  /// Returns the user ID on success. Tokens are stored internally.
  Future<String> signup(String email, String password, String displayName);

  /// Sign out the current user.
  /// Revokes tokens server-side and clears stored credentials.
  Future<void> logout();

  /// Load stored credentials on app startup.
  /// Returns true if a valid session was restored.
  Future<bool> loadStoredCredentials();

  /// Change the current user's password.
  /// Requires the current password for verification.
  /// Throws [AuthException] on failure.
  Future<void> changePassword(String currentPassword, String newPassword);

  /// Change the current user's email address.
  /// Requires the current password for verification.
  /// Throws [AuthException] on failure.
  Future<void> changeEmail(String newEmail, String password);

  /// Request a password reset email for the given email address.
  /// Always succeeds from the client's perspective (to prevent email enumeration).
  Future<void> requestPasswordReset(String email);

  /// The email address pending verification, or null if not in pending state.
  String? get pendingVerificationEmail;

  /// Verify email with the token from the verification link.
  /// Returns the user ID on success. Stores tokens internally.
  /// Throws [AuthException] on failure.
  Future<String> verifyEmail(String token);

  /// Resend verification email for the given email address.
  /// Always succeeds from the client's perspective (prevents email enumeration).
  Future<void> resendVerificationEmail(String email);

  /// Clear the pending verification state and return to unauthenticated.
  void cancelPendingVerification();
}

/// Represents the current authentication state.
enum AuthState {
  /// No user is authenticated.
  unauthenticated,

  /// Authentication is in progress (loading stored credentials, etc.).
  loading,

  /// A user is authenticated.
  authenticated,

  /// User registered but email not yet verified.
  pendingVerification,

  /// An error occurred during authentication.
  error,
}
