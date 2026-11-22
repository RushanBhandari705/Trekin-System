/// Field validation utilities matching server-side rules
class Validators {
  /// Validate full name: 2-60 characters, letters, spaces, dots, apostrophes, hyphens
  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Full name is required';
    }
    final trimmed = value.trim();
    if (trimmed.length < 2 || trimmed.length > 60) {
      return 'Full name must be between 2 and 60 characters';
    }
    final nameRegex = RegExp(r"^[A-Za-z\s.'-]+$");
    if (!nameRegex.hasMatch(trimmed)) {
      return 'Can only contain letters, spaces, dots, apostrophes, and hyphens';
    }
    return null;
  }

  /// Validate email address: standard format, maximum 100 characters
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    final trimmed = value.trim();
    if (trimmed.length > 100) {
      return 'Email cannot exceed 100 characters';
    }
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Validate phone number: exactly 10 digits
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final trimmed = value.trim();
    final phoneRegex = RegExp(r'^\d{10}$');
    if (!phoneRegex.hasMatch(trimmed)) {
      return 'Phone number must be exactly 10 digits';
    }
    return null;
  }

  /// Validate password: 8-64 characters, at least one letter and one number
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8 || value.length > 64) {
      return 'Password must be between 8 and 64 characters';
    }
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(value);
    final hasNumber = RegExp(r'\d').hasMatch(value);
    if (!hasLetter || !hasNumber) {
      return 'Password must contain at least one letter and one number';
    }
    return null;
  }

  /// Validate password confirmation
  static String? validateConfirmPassword(String? password, String? confirmPassword) {
    if (confirmPassword == null || confirmPassword.isEmpty) {
      return 'Confirm your password';
    }
    if (password != confirmPassword) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Validate nationality: mandatory selection
  static String? validateNationality(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please select your nationality';
    }
    return null;
  }

  /// Validate passport number: 6-12 alphanumeric characters
  /// Required for non-Nepali citizens; optional for Nepali
  static String? validatePassportNo(String? passportNo, String? nationality) {
    final isNepali = nationality?.trim().toLowerCase() == 'nepali';
    final trimmed = passportNo?.trim() ?? '';

    if (!isNepali && trimmed.isEmpty) {
      return 'Passport number is required for foreign trekkers';
    }

    if (trimmed.isNotEmpty) {
      final passportRegex = RegExp(r'^[a-zA-Z0-9]{6,12}$');
      if (!passportRegex.hasMatch(trimmed)) {
        return 'Passport must be 6 to 12 alphanumeric characters';
      }
    }

    return null;
  }
}
