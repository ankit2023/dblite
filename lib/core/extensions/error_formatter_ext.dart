extension ErrorFormatter on Object {
  String get formattedMessage {
    if (this is Exception) {
      return toString().replaceFirst('Exception: ', '');
    }

    return "Unexpected error occurred!";
  }
}
