/// All form validators in one place (used by Login, Signup, Forgot Password).
class Validators {
  static final _emailRegex = RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z]{2,})+$');

  static String? fullName(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Full name is required';
    if (t.length < 2) return 'Name must be at least 2 characters';
    if (t.length > 50) return 'Name must be at most 50 characters';
    return null;
  }

  static String? email(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(t)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? v) {
    final t = v ?? '';
    if (t.isEmpty) return 'Password is required';
    if (t.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? confirmPassword(String? v, String original) {
    final t = v ?? '';
    if (t.isEmpty) return 'Please confirm your password';
    if (t != original) return 'Passwords do not match';
    return null;
  }
}
