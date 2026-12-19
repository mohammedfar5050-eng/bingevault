/// Form validators. They return an error message or `null` when valid, which
/// is exactly what `TextFormField.validator` expects. The rules mirror the
/// server-side schemas so most mistakes are caught before any request.
class Validators {
  Validators._();

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? name(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Please enter your name';
    if (value.length < 2) return 'Name must be at least 2 characters';
    if (value.length > 60) return 'Name must be 60 characters or fewer';
    return null;
  }

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Please enter your email';
    if (!_email.hasMatch(value)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? v) {
    final value = v ?? '';
    if (value.isEmpty) return 'Please enter a password';
    if (value.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(value) || !RegExp(r'\d').hasMatch(value)) {
      return 'Use letters and at least one number';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) =>
      (v) => v != original() ? 'Passwords do not match' : null;

  static String? requiredText(String? v, {String field = 'This field', int max = 120}) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return '$field is required';
    if (value.length > max) return '$field must be $max characters or fewer';
    return null;
  }

  static String? optionalText(String? v, {int max = 1000}) =>
      (v?.trim().length ?? 0) > max ? 'Keep this under $max characters' : null;

  /// Whole number in [min, max].
  static String? intInRange(String? v, {required int min, required int max, String field = 'Value'}) {
    final value = int.tryParse(v?.trim() ?? '');
    if (value == null) return '$field must be a whole number';
    if (value < min || value > max) return '$field must be between $min and $max';
    return null;
  }

  /// Watched episodes must not exceed the total.
  static String? watchedEpisodes(String? v, String totalText) {
    final basic = intInRange(v, min: 0, max: 5000, field: 'Watched');
    if (basic != null) return basic;
    final total = int.tryParse(totalText.trim());
    if (total != null && int.parse(v!.trim()) > total) return 'Cannot exceed $total episodes';
    return null;
  }

  static String? serverUrl(String? v) {
    final value = v?.trim() ?? '';
    final uri = Uri.tryParse(value);
    if (value.isEmpty || uri == null || !(uri.isScheme('http') || uri.isScheme('https')) || uri.host.isEmpty) {
      return 'Enter a full address, e.g. https://api.example.com';
    }
    return null;
  }
}
