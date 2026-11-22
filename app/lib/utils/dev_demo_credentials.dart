/// Dev-only demo credentials used strictly in debug mode (kDebugMode).
/// This allows rapid offline testing without typing on mobile keyboards.
class DevDemoCredentials {
  static const String trekkerEmail = 'rushanbhandari3@gmail.com';
  static const String trekkerPassword = 'Password123!';

  static const String officerEmail = 'officer@trek.test';
  static const String officerPassword = 'Officer1234';

  static const String adminEmail = 'admin@trek.test';
  static const String adminPassword = 'Admin1234';

  /// Returns credentials pair (email, password) for the given role string
  static (String email, String password) getCredentialsForRole(String role) {
    switch (role.toLowerCase()) {
      case 'officer':
        return (officerEmail, officerPassword);
      case 'admin':
        return (adminEmail, adminPassword);
      case 'trekker':
      default:
        return (trekkerEmail, trekkerPassword);
    }
  }
}
