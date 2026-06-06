import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

class DbPathNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    return "/storage/emulated/0/dblite/";
  }

  Future<void> changeDbPath() async {
    state = const AsyncLoading();

    final path = await FilePicker.getDirectoryPath(
      initialDirectory: state.value,
      dialogTitle: "Select Database Location",
    );

    state = await AsyncValue.guard(() async {
      return path ?? state.value!;
    });
  }
}

final dbPathProvider = AsyncNotifierProvider<DbPathNotifier, String>(
  DbPathNotifier.new,
);
