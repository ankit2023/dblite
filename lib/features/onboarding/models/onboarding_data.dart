import 'package:equatable/equatable.dart';
import 'package:flutter/cupertino.dart';

class OnboardingData extends Equatable {
  final String title;
  final String description;
  final Widget illustration;

  const OnboardingData({
    required this.title,
    required this.description,
    required this.illustration,
  });

  @override
  List<Object?> get props => [title, description, illustration];
}
