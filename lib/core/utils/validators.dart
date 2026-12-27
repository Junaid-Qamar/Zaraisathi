enum ValidationError {
  required,
  invalidEmail,
  weakPassword,
  passwordMismatch,
  invalidPhone,
  invalidNumber,
  areaTooLarge,
}

/// Plain functions, so they can be unit tested. Null means "valid".
abstract final class Validators {
  static ValidationError? required(String? value) =>
      (value ?? '').trim().isEmpty ? ValidationError.required : null;

  static ValidationError? email(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return ValidationError.required;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)
        ? null
        : ValidationError.invalidEmail;
  }

  /// At least 8 characters with a capital letter, a small letter and a digit.
  static ValidationError? newPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return ValidationError.required;
    final strong = text.length >= 8 &&
        text.contains(RegExp('[A-Z]')) &&
        text.contains(RegExp('[a-z]')) &&
        text.contains(RegExp('[0-9]'));
    return strong ? null : ValidationError.weakPassword;
  }

  static ValidationError? confirmPassword(String? value, String password) =>
      value == password ? null : ValidationError.passwordMismatch;

  static ValidationError? positiveNumber(String? value) {
    final number = double.tryParse((value ?? '').trim());
    return number != null && number > 0 && number.isFinite
        ? null
        : ValidationError.invalidNumber;
  }

  /// Empty is allowed; otherwise between -limit and +limit.
  static ValidationError? optionalRange(String? value, double limit) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final number = double.tryParse(text);
    return number != null && number.abs() <= limit
        ? null
        : ValidationError.invalidNumber;
  }

  static ValidationError? cropArea(String? value, double farmArea) {
    final error = positiveNumber(value);
    if (error != null) return error;
    return double.parse(value!.trim()) <= farmArea
        ? null
        : ValidationError.areaTooLarge;
  }

  /// Pakistani mobile numbers: 03XXXXXXXXX or +923XXXXXXXXX.
  static ValidationError? phone(String? value) {
    final text = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (text.isEmpty) return ValidationError.required;
    return RegExp(r'^(\+92|0)3\d{9}$').hasMatch(text)
        ? null
        : ValidationError.invalidPhone;
  }
}
