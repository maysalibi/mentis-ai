import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/services/ai_service.dart';
import '../../data/services/pdf_service.dart';
import '../theme/palette.dart';

/// Shows a blocking progress dialog while [task] runs. Errors from the AI
/// service or PDF reader are shown as a snackbar (with a Settings shortcut
/// when the problem is a missing key) and `null` is returned.
Future<T?> runWithProgress<T>(
  BuildContext context,
  String message,
  Future<T> Function() task,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);

  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(canPop: false, child: _ProgressDialog(message: message)),
  ));
  await Future<void>.delayed(const Duration(milliseconds: 60));

  T? result;
  String? error;
  try {
    result = await task();
  } on AiException catch (e) {
    error = e.message;
  } on PdfException catch (e) {
    error = e.message;
  } catch (_) {
    error = 'Something went wrong. Please try again.';
  }
  navigator.pop();

  if (error != null) {
    final needsKey = error.contains('API key');
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(error),
          duration: const Duration(seconds: 6),
          action: needsKey
              ? SnackBarAction(label: 'Settings', onPressed: () => router.push('/settings'))
              : null,
        ),
      );
  }
  return result;
}

class _ProgressDialog extends StatelessWidget {
  const _ProgressDialog({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Dialog(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 3, color: p.primaryDeep),
            ),
            const SizedBox(width: 18),
            Expanded(child: Text(message, style: const TextStyle(height: 1.4))),
          ],
        ),
      ),
    );
  }
}
