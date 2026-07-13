import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_states.dart';
import '../../auth/domain/models.dart';
import '../data/listings_repository.dart';

class SeekerBrowseScreen extends ConsumerWidget {
  const SeekerBrowseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitsAsync = ref.watch(browseUnitsProvider);
    final estatesAsync = ref.watch(estatesProvider);
    final filters = ref.watch(browseFiltersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('NyumbaFind'),
        actions: [
          IconButton(
            tooltip: 'Favorites',
            onPressed: () => context.push('/favorites'),
            icon: const Icon(Icons.favorite_border),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: estatesAsync.when(
              loading: () => const Center(child: LinearProgressIndicator()),
              error: (e, _) => const SizedBox.shrink(),
              data: (estates) {
                return ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('All Nairobi'),
                        selected: filters.estateId == null,
                        onSelected: (_) {
                          ref
                              .read(browseFiltersProvider.notifier)
                              .setEstate(null);
                        },
                      ),
                    ),
                    ...estates.map(
                      (estate) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(estate.name),
                          selected: filters.estateId == estate.id,
                          onSelected: (_) {
                            ref
                                .read(browseFiltersProvider.notifier)
                                .setEstate(estate.id);
                          },
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final beds in [0, 1, 2, 3])
                        ChoiceChip(
                          label: Text(beds == 0 ? 'Bedsitter' : '${beds}BR'),
                          selected: filters.bedrooms == beds,
                          onSelected: (selected) {
                            ref
                                .read(browseFiltersProvider.notifier)
                                .setBedrooms(selected ? beds : null);
                          },
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Rent filter',
                  onPressed: () => _showRentFilter(context, ref, filters),
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
          ),
          Expanded(
            child: unitsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => AppErrorState(
                message: e.toString(),
                onRetry: () => ref.invalidate(browseUnitsProvider),
              ),
              data: (units) {
                if (units.isEmpty) {
                  return AppEmptyState(
                    title: 'No vacant units',
                    message:
                        'Try another estate or bedroom filter. Landlords update vacancy in real time.',
                    action: TextButton(
                      onPressed: () {
                        ref.read(browseFiltersProvider.notifier).reset();
                        ref.invalidate(browseUnitsProvider);
                      },
                      child: const Text('Clear filters'),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(browseUnitsProvider);
                    await ref.read(browseUnitsProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: units.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return UnitCard(
                        unit: units[index],
                        onTap: () => context.push('/units/${units[index].id}'),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRentFilter(
    BuildContext context,
    WidgetRef ref,
    BrowseFilters filters,
  ) async {
    final minController =
        TextEditingController(text: filters.minRent?.toString() ?? '');
    final maxController =
        TextEditingController(text: filters.maxRent?.toString() ?? '');

    final applied = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            8,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Rent (KES)', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                controller: minController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Minimum'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: maxController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Maximum'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Apply'),
              ),
            ],
          ),
        );
      },
    );

    if (applied == true) {
      ref.read(browseFiltersProvider.notifier).setRentRange(
            minRent: int.tryParse(minController.text.trim()),
            maxRent: int.tryParse(maxController.text.trim()),
          );
    }
  }
}

class UnitCard extends StatelessWidget {
  const UnitCard({super.key, required this.unit, required this.onTap});

  final RentalUnit unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final estate = unit.property?.estateName ?? 'Nairobi';
    final cover = unit.coverUrl;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.mist),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: cover == null
                      ? Container(
                          color: AppColors.mist,
                          child: const Icon(Icons.apartment, size: 40),
                        )
                      : CachedNetworkImage(
                          imageUrl: cover,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(color: AppColors.mist),
                          errorWidget: (_, _, _) =>
                              const Icon(Icons.broken_image_outlined),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatKes(unit.rentKes),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${bedroomsLabel(unit.bedrooms)} · ${unit.property?.name ?? 'Property'} · $estate',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${unit.vacancyStatus.label} · updated ${timeago.format(unit.vacancyUpdatedAt)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.forestDark,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
