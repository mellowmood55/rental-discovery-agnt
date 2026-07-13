import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_states.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/models.dart';
import '../../landlord_properties/presentation/landlord_screens.dart';
import '../../seeker_browse/data/listings_repository.dart';

final caretakerPropertiesProvider =
    FutureProvider<List<PropertySummary>>((ref) async {
  final profile = await ref.watch(profileProvider.future);
  if (profile == null) return [];
  return ref
      .watch(listingsRepositoryProvider)
      .fetchCaretakerProperties(profile.id);
});

class CaretakerHomeScreen extends ConsumerWidget {
  const CaretakerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propertiesAsync = ref.watch(caretakerPropertiesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assigned properties'),
        actions: [
          IconButton(
            tooltip: 'Accept another invite',
            onPressed: () => context.push('/caretaker/accept-invite'),
            icon: const Icon(Icons.vpn_key_outlined),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: propertiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(caretakerPropertiesProvider),
        ),
        data: (properties) {
          if (properties.isEmpty) {
            return AppEmptyState(
              title: 'No assignments yet',
              message:
                  'Ask your landlord for an invite code, then accept it here.',
              action: FilledButton(
                onPressed: () => context.push('/caretaker/accept-invite'),
                child: const Text('Enter invite code'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(caretakerPropertiesProvider);
              await ref.read(caretakerPropertiesProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: properties.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final property = properties[index];
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.mist),
                  ),
                  tileColor: Colors.white,
                  title: Text(property.name),
                  subtitle: Text(property.estateName ?? 'Nairobi'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push('/caretaker/properties/${property.id}'),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class CaretakerPropertyScreen extends ConsumerWidget {
  const CaretakerPropertyScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitsAsync = ref.watch(propertyUnitsProvider(propertyId));

    return Scaffold(
      appBar: AppBar(title: const Text('Manage units')),
      body: unitsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorState(message: e.toString()),
        data: (units) {
          if (units.isEmpty) {
            return const AppEmptyState(
              title: 'No units',
              message: 'The landlord has not added units on this property yet.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: units.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final unit = units[index];
              return Card(
                child: ListTile(
                  title: Text('Unit ${unit.label} · ${formatKes(unit.rentKes)}'),
                  subtitle: Text(
                    '${bedroomsLabel(unit.bedrooms)} · ${unit.vacancyStatus.label}',
                  ),
                  trailing: PopupMenuButton<VacancyStatus>(
                    onSelected: (status) async {
                      await ref
                          .read(listingsRepositoryProvider)
                          .setVacancyStatus(unit.id, status);
                      ref.invalidate(propertyUnitsProvider(propertyId));
                      ref.invalidate(browseUnitsProvider);
                    },
                    itemBuilder: (context) => VacancyStatus.values
                        .map(
                          (s) => PopupMenuItem(
                            value: s,
                            child: Text(s.label),
                          ),
                        )
                        .toList(),
                  ),
                  onTap: () => context.push(
                    '/landlord/properties/$propertyId/units/${unit.id}/media',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class AcceptInviteScreen extends ConsumerStatefulWidget {
  const AcceptInviteScreen({super.key});

  @override
  ConsumerState<AcceptInviteScreen> createState() => _AcceptInviteScreenState();
}

class _AcceptInviteScreenState extends ConsumerState<AcceptInviteScreen> {
  final _codeController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(listingsRepositoryProvider)
          .acceptCaretakerInvite(_codeController.text.trim());
      ref.invalidate(profileProvider);
      ref.invalidate(caretakerPropertiesProvider);
      if (mounted) context.go('/');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accept invite')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Enter the code from your landlord. You will only manage units on that property.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Invite code'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _loading ? null : _accept,
            child: _loading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Join property'),
          ),
        ],
      ),
    );
  }
}
