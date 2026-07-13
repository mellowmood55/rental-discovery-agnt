import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_states.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/models.dart';
import '../../favorites/data/favorites_repository.dart';
import '../../seeker_browse/data/listings_repository.dart';

class UnitDetailScreen extends ConsumerWidget {
  const UnitDetailScreen({super.key, required this.unitId});

  final String unitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitAsync = ref.watch(unitDetailProvider(unitId));
    final favoriteIds = ref.watch(favoriteIdsProvider).asData?.value ?? {};

    return unitAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: AppErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(unitDetailProvider(unitId)),
        ),
      ),
      data: (unit) {
        if (unit == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const AppEmptyState(
              title: 'Unit not found',
              message: 'It may have been taken or removed.',
            ),
          );
        }

        final isFavorite = favoriteIds.contains(unit.id);
        final phone = unit.property?.contactPhone;

        return Scaffold(
          appBar: AppBar(
            title: Text(unit.property?.name ?? 'Unit ${unit.label}'),
            actions: [
              IconButton(
                tooltip: isFavorite ? 'Remove favorite' : 'Save',
                onPressed: () async {
                  final profile = await ref.read(profileProvider.future);
                  if (profile == null) return;
                  final repo = ref.read(favoritesRepositoryProvider);
                  if (isFavorite) {
                    await repo.remove(profile.id, unit.id);
                  } else {
                    await repo.add(profile.id, unit.id);
                  }
                  ref.invalidate(favoriteIdsProvider);
                  ref.invalidate(favoriteUnitsProvider);
                },
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? AppColors.clay : null,
                ),
              ),
              IconButton(
                tooltip: 'Report listing',
                onPressed: () => _showReportSheet(context, ref, unit.id),
                icon: const Icon(Icons.flag_outlined),
              ),
            ],
          ),
          body: ListView(
            children: [
              SizedBox(
                height: 260,
                child: unit.media.isEmpty
                    ? Container(
                        color: AppColors.mist,
                        child: const Center(
                          child: Icon(Icons.apartment, size: 64),
                        ),
                      )
                    : PageView.builder(
                        itemCount: unit.media.length,
                        itemBuilder: (context, index) {
                          final media = unit.media[index];
                          if (media.isVideo) {
                            return Container(
                              color: AppColors.ink,
                              child: const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.play_circle_outline,
                                      color: Colors.white,
                                      size: 56,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Video available — open from gallery URL in a later release',
                                      style: TextStyle(color: Colors.white70),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                          return CachedNetworkImage(
                            imageUrl: media.publicUrl ?? '',
                            fit: BoxFit.cover,
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatKes(unit.rentKes),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Deposit ${unit.depositMonths} month(s) · ${bedroomsLabel(unit.bedrooms)} · Unit ${unit.label}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${unit.property?.estateName ?? 'Nairobi'}'
                      '${unit.property?.landmark.isNotEmpty == true ? ' · near ${unit.property!.landmark}' : ''}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${unit.vacancyStatus.label} · updated ${timeago.format(unit.vacancyUpdatedAt)}',
                      style: TextStyle(color: AppColors.forestDark),
                    ),
                    const SizedBox(height: 20),
                    const SectionHeader('Utilities'),
                    Text('Water: ${unit.waterType.label}'),
                    Text('Power: ${unit.powerType.label}'),
                    if (unit.amenities.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const SectionHeader('Amenities'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: unit.amenities
                            .map((a) => Chip(label: Text(a)))
                            .toList(),
                      ),
                    ],
                    if (unit.description.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const SectionHeader('About this unit'),
                      Text(unit.description),
                    ],
                    const SizedBox(height: 16),
                    const SectionHeader('Contact'),
                    Text(
                      'Verified ${unit.property?.contactLabel ?? 'contact'} — no agency middleman.',
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: phone == null || phone.isEmpty
                          ? null
                          : () => launchPhoneCall(phone),
                      icon: const Icon(Icons.call),
                      label: const Text('Call'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: phone == null || phone.isEmpty
                          ? null
                          : () => launchWhatsApp(
                                phone,
                                message:
                                    'Hi, I saw unit ${unit.label} at ${unit.property?.name ?? 'your property'} on NyumbaFind.',
                              ),
                      icon: const Icon(Icons.chat),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showReportSheet(
    BuildContext context,
    WidgetRef ref,
    String unitId,
  ) async {
    ReportReason reason = ReportReason.fakeListing;
    final notesController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                  Text(
                    'Report listing',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Help keep NyumbaFind free of scams and agents.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ReportReason>(
                    initialValue: reason,
                    items: ReportReason.values
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(r.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => reason = value);
                      }
                    },
                    decoration: const InputDecoration(labelText: 'Reason'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Details (optional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      await ref.read(reportsRepositoryProvider).submit(
                            unitId: unitId,
                            reason: reason,
                            notes: notesController.text,
                          );
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Report submitted')),
                        );
                      }
                    },
                    child: const Text('Submit report'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
