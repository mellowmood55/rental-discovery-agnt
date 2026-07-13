import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_states.dart';
import '../../seeker_browse/presentation/seeker_browse_screen.dart';
import '../data/favorites_repository.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(favoriteUnitsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Saved units')),
      body: favoritesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(favoriteUnitsProvider),
        ),
        data: (units) {
          if (units.isEmpty) {
            return const AppEmptyState(
              title: 'No favorites yet',
              message: 'Save vacant units while you compare estates across Nairobi.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(favoriteUnitsProvider);
              await ref.read(favoriteUnitsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: units.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final unit = units[index];
                return UnitCard(
                  unit: unit,
                  onTap: () => context.push('/units/${unit.id}'),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
