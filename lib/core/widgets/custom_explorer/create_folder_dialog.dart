import 'package:dblite/core/widgets/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

Future<String?> showCreateFolderDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) {
      return _CreateFolderDialog();
    },
  );
}

class _CreateFolderDialog extends StatefulWidget {
  const _CreateFolderDialog();

  @override
  State<_CreateFolderDialog> createState() => __CreateFolderDialogState();
}

class __CreateFolderDialogState extends State<_CreateFolderDialog> {
  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: AlertDialog(
        insetPadding: EdgeInsets.all(24).r,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        title: SizedBox(
          width: 500.w,
          child: Text(
            "Create Folder",
            style: GoogleFonts.outfit(fontSize: 18.sp, fontWeight: FontWeight.bold),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: folderNameController,
              hintText: "Enter folder name",
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return "Folder name cannot be empty";
                } else if (RegExp(r'[\/*?:"<>|]').hasMatch(value)) {
                  return "Folder name cannot contain special characters";
                } else if (value.trim().length > 255) {
                  return "Folder name cannot be more than 255 characters";
                }
                return null;
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: context.pop, child: const Text("Cancel")),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              context.pop(folderNameController.text.trim());
            },
            child: const Text("Create"),
          ),
        ],
      ),
    );
  }

  final folderNameController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    folderNameController.dispose();
    super.dispose();
  }
}
