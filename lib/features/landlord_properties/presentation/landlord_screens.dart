import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_states.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/models.dart';
import '../../seeker_browse/data/listings_repository.dart';

final landlordPropertiesProvider =
    FutureProvider<List<PropertySummary>>((ref) async {
  final profile = await ref.watch(profileProvider.future);
  if (profile == null) return [];
  return ref
      .watch(listingsRepositoryProvider)
      .fetchLandlordProperties(profile.id);
});

final propertyUnitsProvider =
    FutureProvider.family<List<RentalUnit>, String>((ref, propertyId) async {
  return ref.watch(listingsRepositoryProvider).fetchUnitsForProperty(propertyId);
});

final propertyInvitesProvider =
    FutureProvider.family<List<CaretakerInvite>, String>((ref, propertyId) {
  return ref.watch(listingsRepositoryProvider).fetchInvites(propertyId);
});

class LandlordHomeScreen extends ConsumerWidget {
  const LandlordHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propertiesAsync = ref.watch(landlordPropertiesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My properties'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/landlord/properties/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add property'),
      ),
      body: propertiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(landlordPropertiesProvider),
        ),
        data: (properties) {
          if (properties.isEmpty) {
            return AppEmptyState(
              title: 'No properties yet',
              message:
                  'Add a Nairobi building, then list vacant units with real photos.',
              action: FilledButton(
                onPressed: () => context.push('/landlord/properties/new'),
                child: const Text('Add property'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(landlordPropertiesProvider);
              await ref.read(landlordPropertiesProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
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
                  subtitle: Text(
                    '${property.estateName ?? 'Nairobi'}'
                    '${property.landmark.isNotEmpty ? ' · ${property.landmark}' : ''}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push('/landlord/properties/${property.id}'),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class CreatePropertyScreen extends ConsumerStatefulWidget {
  const CreatePropertyScreen({super.key});

  @override
  ConsumerState<CreatePropertyScreen> createState() =>
      _CreatePropertyScreenState();
}

class _CreatePropertyScreenState extends ConsumerState<CreatePropertyScreen> {
  final _nameController = TextEditingController();
  final _landmarkController = TextEditingController();
  String? _estateId;
  PrimaryContact _primaryContact = PrimaryContact.landlord;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final estateId = _estateId;
      if (estateId == null) throw StateError('Choose a Nairobi estate');
      if (_nameController.text.trim().isEmpty) {
        throw StateError('Enter a property name');
      }
      final property =
          await ref.read(listingsRepositoryProvider).createProperty(
                name: _nameController.text,
                estateId: estateId,
                landmark: _landmarkController.text,
                primaryContact: _primaryContact,
              );
      ref.invalidate(landlordPropertiesProvider);
      if (mounted) {
        context.go('/landlord/properties/${property.id}');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estatesAsync = ref.watch(estatesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('New property')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Building / property name',
            ),
          ),
          const SizedBox(height: 16),
          estatesAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(e.toString()),
            data: (estates) {
              return DropdownButtonFormField<String>(
                initialValue: _estateId,
                decoration: const InputDecoration(labelText: 'Nairobi estate'),
                items: estates
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.id,
                        child: Text(e.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _estateId = value),
              );
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _landmarkController,
            decoration: const InputDecoration(
              labelText: 'Landmark (optional)',
              hintText: 'Near Yaya Centre',
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<PrimaryContact>(
            initialValue: _primaryContact,
            decoration: const InputDecoration(
              labelText: 'Primary contact for seekers',
            ),
            items: const [
              DropdownMenuItem(
                value: PrimaryContact.landlord,
                child: Text('Landlord'),
              ),
              DropdownMenuItem(
                value: PrimaryContact.caretaker,
                child: Text('Assigned caretaker'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _primaryContact = value);
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Create property'),
          ),
        ],
      ),
    );
  }
}

class PropertyDetailScreen extends ConsumerWidget {
  const PropertyDetailScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final properties = ref.watch(landlordPropertiesProvider).asData?.value ?? [];
    final property = properties.cast<PropertySummary?>().firstWhere(
          (p) => p?.id == propertyId,
          orElse: () => null,
        );
    final unitsAsync = ref.watch(propertyUnitsProvider(propertyId));
    final invitesAsync = ref.watch(propertyInvitesProvider(propertyId));

    return Scaffold(
      appBar: AppBar(
        title: Text(property?.name ?? 'Property'),
        actions: [
          IconButton(
            tooltip: 'Invite caretaker',
            onPressed: () => _inviteCaretaker(context, ref),
            icon: const Icon(Icons.person_add_alt_1),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/landlord/properties/$propertyId/units/new'),
        icon: const Icon(Icons.add_home_work),
        label: const Text('Add unit'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          if (property != null)
            Text(
              '${property.estateName ?? 'Nairobi'}'
              '${property.landmark.isNotEmpty ? ' · ${property.landmark}' : ''}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          const SizedBox(height: 20),
          const SectionHeader('Units'),
          unitsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text(e.toString()),
            data: (units) {
              if (units.isEmpty) {
                return const Text('No units yet. Add a vacant unit with photos.');
              }
              return Column(
                children: units
                    .map(
                      (unit) => Card(
                        child: ListTile(
                          title: Text(
                            'Unit ${unit.label} · ${formatKes(unit.rentKes)}',
                          ),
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
                            child: const Icon(Icons.more_vert),
                          ),
                          onTap: () => context.push(
                            '/landlord/properties/$propertyId/units/${unit.id}/media',
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 24),
          const SectionHeader('Caretaker invites'),
          invitesAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(e.toString()),
            data: (invites) {
              if (invites.isEmpty) {
                return const Text(
                  'No invites yet. Use the person+ icon to create a code.',
                );
              }
              return Column(
                children: invites
                    .map(
                      (invite) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(invite.code),
                        subtitle: Text(
                          '${invite.status} · expires ${invite.expiresAt.toLocal()}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Copy code',
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: invite.code),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Invite code copied')),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _inviteCaretaker(BuildContext context, WidgetRef ref) async {
    final invite = await ref
        .read(listingsRepositoryProvider)
        .createCaretakerInvite(propertyId: propertyId);
    ref.invalidate(propertyInvitesProvider(propertyId));
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Caretaker invite'),
          content: Text(
            'Share this code with your caretaker:\n\n${invite.code}\n\nThey sign in with their phone and enter the code. Agencies cannot use invites.',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: invite.code));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Copy and close'),
            ),
          ],
        );
      },
    );
  }
}

class CreateUnitScreen extends ConsumerStatefulWidget {
  const CreateUnitScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  ConsumerState<CreateUnitScreen> createState() => _CreateUnitScreenState();
}

class _CreateUnitScreenState extends ConsumerState<CreateUnitScreen> {
  final _labelController = TextEditingController();
  final _rentController = TextEditingController();
  final _depositController = TextEditingController(text: '1');
  final _descriptionController = TextEditingController();
  int _bedrooms = 1;
  WaterType _water = WaterType.borehole;
  PowerType _power = PowerType.prepaid;
  final _amenities = <String>{};
  bool _loading = false;
  String? _error;

  static const _amenityOptions = [
    'Parking',
    'Security',
    'Balcony',
    'Furnished',
    'Water tank',
    'Backup power',
  ];

  @override
  void dispose() {
    _labelController.dispose();
    _rentController.dispose();
    _depositController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rent = int.tryParse(_rentController.text.trim());
      if (_labelController.text.trim().isEmpty) {
        throw StateError('Enter a unit label (e.g. B12)');
      }
      if (rent == null || rent <= 0) {
        throw StateError('Enter rent in KES');
      }
      final unit = await ref.read(listingsRepositoryProvider).createUnit(
            propertyId: widget.propertyId,
            label: _labelController.text,
            bedrooms: _bedrooms,
            rentKes: rent,
            depositMonths: double.tryParse(_depositController.text) ?? 1,
            waterType: _water,
            powerType: _power,
            amenities: _amenities.toList(),
            description: _descriptionController.text,
          );
      ref.invalidate(propertyUnitsProvider(widget.propertyId));
      ref.invalidate(browseUnitsProvider);
      if (mounted) {
        context.go(
          '/landlord/properties/${widget.propertyId}/units/${unit.id}/media',
        );
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New vacant unit')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _labelController,
            decoration: const InputDecoration(
              labelText: 'Unit label',
              hintText: 'B12',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _rentController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Monthly rent (KES)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _depositController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Deposit (months)'),
          ),
          const SizedBox(height: 16),
          Text('Bedrooms', style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              for (final beds in [0, 1, 2, 3, 4])
                ChoiceChip(
                  label: Text(beds == 0 ? 'Bedsitter' : '$beds'),
                  selected: _bedrooms == beds,
                  onSelected: (_) => setState(() => _bedrooms = beds),
                ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<WaterType>(
            initialValue: _water,
            decoration: const InputDecoration(labelText: 'Water'),
            items: WaterType.values
                .map((w) => DropdownMenuItem(value: w, child: Text(w.label)))
                .toList(),
            onChanged: (v) => setState(() => _water = v ?? _water),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<PowerType>(
            initialValue: _power,
            decoration: const InputDecoration(labelText: 'Power'),
            items: PowerType.values
                .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                .toList(),
            onChanged: (v) => setState(() => _power = v ?? _power),
          ),
          const SizedBox(height: 16),
          Text('Amenities', style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: _amenityOptions
                .map(
                  (a) => FilterChip(
                    label: Text(a),
                    selected: _amenities.contains(a),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _amenities.add(a);
                        } else {
                          _amenities.remove(a);
                        }
                      });
                    },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _descriptionController,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save unit'),
          ),
        ],
      ),
    );
  }
}

class UnitMediaScreen extends ConsumerStatefulWidget {
  const UnitMediaScreen({
    super.key,
    required this.propertyId,
    required this.unitId,
  });

  final String propertyId;
  final String unitId;

  @override
  ConsumerState<UnitMediaScreen> createState() => _UnitMediaScreenState();
}

class _UnitMediaScreenState extends ConsumerState<UnitMediaScreen> {
  bool _uploading = false;

  Future<void> _pickAndUpload({required bool video}) async {
    final picker = ImagePicker();
    final file = video
        ? await picker.pickVideo(source: ImageSource.gallery)
        : await picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 75,
            maxWidth: 1600,
          );
    if (file == null) return;

    setState(() => _uploading = true);
    try {
      final units =
          await ref.read(propertyUnitsProvider(widget.propertyId).future);
      final unit = units.firstWhere((u) => u.id == widget.unitId);
      await ref.read(listingsRepositoryProvider).uploadUnitMedia(
            unitId: widget.unitId,
            file: File(file.path),
            isVideo: video,
            sortOrder: unit.media.length,
          );
      ref.invalidate(propertyUnitsProvider(widget.propertyId));
      ref.invalidate(unitDetailProvider(widget.unitId));
      ref.invalidate(browseUnitsProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unitsAsync = ref.watch(propertyUnitsProvider(widget.propertyId));

    return Scaffold(
      appBar: AppBar(title: const Text('Unit media')),
      body: unitsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorState(message: e.toString()),
        data: (units) {
          final unit = units.cast<RentalUnit?>().firstWhere(
                (u) => u?.id == widget.unitId,
                orElse: () => null,
              );
          if (unit == null) {
            return const AppEmptyState(
              title: 'Unit not found',
              message: 'Go back and reopen the unit.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Add clear photos of the vacant unit (not only the gate). Short video optional.',
              ),
              const SizedBox(height: 16),
              if (unit.media.isEmpty)
                const Text('No media yet.')
              else
                ...unit.media.map(
                  (m) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      m.isVideo ? Icons.videocam : Icons.image,
                    ),
                    title: Text(m.storagePath),
                  ),
                ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _uploading ? null : () => _pickAndUpload(video: false),
                icon: const Icon(Icons.photo_library),
                label: const Text('Add photo'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _uploading ? null : () => _pickAndUpload(video: true),
                icon: const Icon(Icons.video_library),
                label: const Text('Add short video'),
              ),
              if (_uploading) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
            ],
          );
        },
      ),
    );
  }
}
