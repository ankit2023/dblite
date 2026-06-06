abstract final class FormValidators {
  static String? validateRequiredField(String? value) {
    if (value == null || value.isEmpty) {
      return "This field is required.";
    }

    return null;
  }
}
