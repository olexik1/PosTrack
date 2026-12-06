import 'package:flutter/material.dart';
import 'package:mail_tracking_service/theme/app_colors.dart';

class AsyncBody extends StatelessWidget {
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final Widget child;

  const AsyncBody({
    super.key,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 40),
            Text(error!),
            TextButton(onPressed: onRetry, child: const Text('Повторити')),
          ],
        ),
      );
    }
    return child;
  }
}