import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.asyncValue,
    required this.builder,
    this.onRetry,
    this.empty,
  });

  final AsyncSnapshotLike<T> asyncValue;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    if (asyncValue.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (asyncValue.hasError) {
      return AppErrorState(
        message: asyncValue.errorMessage ?? 'Something went wrong',
        onRetry: onRetry,
      );
    }
    final data = asyncValue.data;
    if (data == null) {
      return empty ?? const SizedBox.shrink();
    }
    if (data is List && data.isEmpty) {
      return empty ??
          const AppEmptyState(
            title: 'Nothing here yet',
            message: 'Pull to refresh or try a different filter.',
          );
    }
    return builder(data);
  }
}

/// Lightweight adapter so widgets can accept Riverpod AsyncValue without
/// importing riverpod in every call site unnecessarily.
class AsyncSnapshotLike<T> {
  const AsyncSnapshotLike({
    required this.isLoading,
    required this.hasError,
    this.data,
    this.errorMessage,
  });

  final bool isLoading;
  final bool hasError;
  final T? data;
  final String? errorMessage;
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.home_work_outlined, size: 48, color: AppColors.forest),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.ink.withValues(alpha: 0.7),
                  ),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class AppErrorState extends StatelessWidget {
  const AppErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
