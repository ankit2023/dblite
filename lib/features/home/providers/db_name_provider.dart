import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dbNameProvider = Provider.autoDispose<TextEditingController>((ref) {
  final controller = TextEditingController(text: "my_db");
  ref.onDispose(controller.dispose);
  return controller;
});
