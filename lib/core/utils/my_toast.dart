import 'package:flutter/widgets.dart';
import 'package:toastification/toastification.dart';

abstract final class MyToast {
  static void success(String message) {
    toastification.show(
      description: Text(message),
      type: ToastificationType.success,
      style: ToastificationStyle.fillColored,
      autoCloseDuration: const Duration(seconds: 5),
      alignment: Alignment.bottomCenter,
    );
  }

  static void info(String message) {
    toastification.show(
      description: Text(message),
      type: ToastificationType.info,
      style: ToastificationStyle.fillColored,
      autoCloseDuration: const Duration(seconds: 5),
      alignment: Alignment.bottomCenter,
    );
  }

  static void warning(String message) {
    toastification.show(
      description: Text(message),
      type: ToastificationType.warning,
      style: ToastificationStyle.fillColored,
      autoCloseDuration: const Duration(seconds: 5),
      alignment: Alignment.bottomCenter,
    );
  }

  static void error(String message) {
    toastification.show(
      description: Text(message),
      type: ToastificationType.error,
      style: ToastificationStyle.fillColored,
      autoCloseDuration: const Duration(seconds: 5),
      alignment: Alignment.bottomCenter,
    );
  }

  static void dismissAll() {
    toastification.dismissAll();
  }
}
