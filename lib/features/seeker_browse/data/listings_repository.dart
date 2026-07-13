import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/data/auth_repository.dart';
import '../../auth/domain/models.dart';

class ListingsRepository {
  ListingsRepository(this._client);

  final SupabaseClient? _client;

  static const _unitSelect = '''
id, property_id, label, bedrooms, rent_kes, deposit_months, water_type,
power_type, amenities, vacancy_status, vacancy_updated_at, description,
properties (
  id, landlord_id, name, estate_id, landmark, primary_contact,
  nairobi_estates ( id, name, slug ),
  landlord:profiles!properties_landlord_id_fkey ( id, phone, full_name ),
  property_caretakers (
    status,
    caretaker:profiles!property_caretakers_caretaker_id_fkey ( id, phone, full_name )
  )
),
unit_media ( id, unit_id, storage_path, media_type, sort_order )
''';

  Future<List<NairobiEstate>> fetchEstates() async {
    final client = _require();
    final rows = await client
        .from('nairobi_estates')
        .select()
        .order('sort_order');
    return (rows as List)
        .map((e) => NairobiEstate.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<RentalUnit>> browseUnits(BrowseFilters filters) async {
    final client = _require();
    var query = client
        .from('units')
        .select(_unitSelect)
        .inFilter('vacancy_status', ['vacant', 'under_offer']);

    if (filters.bedrooms != null) {
      query = query.eq('bedrooms', filters.bedrooms!);
    }
    if (filters.minRent != null) {
      query = query.gte('rent_kes', filters.minRent!);
    }
    if (filters.maxRent != null) {
      query = query.lte('rent_kes', filters.maxRent!);
    }

    final rows = await query.order('vacancy_updated_at', ascending: false);
    var units = (rows as List)
        .map((row) => _mapUnit(Map<String, dynamic>.from(row as Map)))
        .toList();

    if (filters.estateId != null) {
      units = units
          .where((u) => u.property?.estateId == filters.estateId)
          .toList();
    }

    return units;
  }

  Future<RentalUnit?> fetchUnit(String unitId) async {
    final client = _require();
    final row = await client
        .from('units')
        .select(_unitSelect)
        .eq('id', unitId)
        .maybeSingle();
    if (row == null) return null;
    return _mapUnit(Map<String, dynamic>.from(row));
  }

  Future<List<PropertySummary>> fetchLandlordProperties(String landlordId) async {
    final client = _require();
    final rows = await client
        .from('properties')
        .select('''
id, landlord_id, name, estate_id, landmark, primary_contact,
nairobi_estates ( id, name, slug ),
landlord:profiles!properties_landlord_id_fkey ( id, phone, full_name ),
property_caretakers (
  status,
  caretaker:profiles!property_caretakers_caretaker_id_fkey ( id, phone, full_name )
)
''')
        .eq('landlord_id', landlordId)
        .order('created_at', ascending: false);

    return (rows as List)
        .map(
          (e) => PropertySummary.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<List<RentalUnit>> fetchUnitsForProperty(String propertyId) async {
    final client = _require();
    final rows = await client
        .from('units')
        .select(_unitSelect)
        .eq('property_id', propertyId)
        .order('label');
    return (rows as List)
        .map((row) => _mapUnit(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<List<PropertySummary>> fetchCaretakerProperties(String caretakerId) async {
    final client = _require();
    final rows = await client
        .from('property_caretakers')
        .select('''
property_id,
properties (
  id, landlord_id, name, estate_id, landmark, primary_contact,
  nairobi_estates ( id, name, slug ),
  landlord:profiles!properties_landlord_id_fkey ( id, phone, full_name )
)
''')
        .eq('caretaker_id', caretakerId)
        .eq('status', 'active');

    return (rows as List).map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      final property = Map<String, dynamic>.from(map['properties'] as Map);
      return PropertySummary.fromJson(property);
    }).toList();
  }

  Future<PropertySummary> createProperty({
    required String name,
    required String estateId,
    required String landmark,
    required PrimaryContact primaryContact,
  }) async {
    final client = _require();
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Not signed in');

    final row = await client
        .from('properties')
        .insert({
          'landlord_id': userId,
          'name': name.trim(),
          'estate_id': estateId,
          'landmark': landmark.trim(),
          'primary_contact': primaryContact.dbValue,
        })
        .select('''
id, landlord_id, name, estate_id, landmark, primary_contact,
nairobi_estates ( id, name, slug )
''')
        .single();

    return PropertySummary.fromJson(Map<String, dynamic>.from(row));
  }

  Future<RentalUnit> createUnit({
    required String propertyId,
    required String label,
    required int bedrooms,
    required int rentKes,
    required double depositMonths,
    required WaterType waterType,
    required PowerType powerType,
    required List<String> amenities,
    required String description,
  }) async {
    final client = _require();
    final row = await client
        .from('units')
        .insert({
          'property_id': propertyId,
          'label': label.trim(),
          'bedrooms': bedrooms,
          'rent_kes': rentKes,
          'deposit_months': depositMonths,
          'water_type': waterType.dbValue,
          'power_type': powerType.dbValue,
          'amenities': amenities,
          'description': description.trim(),
          'vacancy_status': VacancyStatus.vacant.dbValue,
        })
        .select(_unitSelect)
        .single();
    return _mapUnit(Map<String, dynamic>.from(row));
  }

  Future<void> updateUnit({
    required String unitId,
    required Map<String, dynamic> patch,
  }) async {
    final client = _require();
    await client.from('units').update(patch).eq('id', unitId);
  }

  Future<void> setVacancyStatus(String unitId, VacancyStatus status) async {
    await updateUnit(
      unitId: unitId,
      patch: {'vacancy_status': status.dbValue},
    );
  }

  Future<UnitMedia> uploadUnitMedia({
    required String unitId,
    required File file,
    required bool isVideo,
    required int sortOrder,
  }) async {
    final client = _require();
    final ext = file.path.split('.').last.toLowerCase();
    final path =
        '$unitId/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await client.storage.from('unit-media').upload(
          path,
          file,
          fileOptions: FileOptions(
            upsert: true,
            contentType: isVideo ? 'video/mp4' : 'image/jpeg',
          ),
        );

    final row = await client
        .from('unit_media')
        .insert({
          'unit_id': unitId,
          'storage_path': path,
          'media_type': isVideo ? 'video' : 'image',
          'sort_order': sortOrder,
        })
        .select()
        .single();

    final url = client.storage.from('unit-media').getPublicUrl(path);
    return UnitMedia.fromJson(Map<String, dynamic>.from(row), publicUrl: url);
  }

  Future<CaretakerInvite> createCaretakerInvite({
    required String propertyId,
    String? phone,
  }) async {
    final client = _require();
    final row = await client.rpc(
      'create_caretaker_invite',
      params: {
        'p_property_id': propertyId,
        'p_phone': phone,
      },
    );
    return CaretakerInvite.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<String> acceptCaretakerInvite(String code) async {
    final client = _require();
    final propertyId = await client.rpc(
      'accept_caretaker_invite',
      params: {'invite_code': code},
    );
    return propertyId as String;
  }

  Future<List<CaretakerInvite>> fetchInvites(String propertyId) async {
    final client = _require();
    final rows = await client
        .from('caretaker_invites')
        .select()
        .eq('property_id', propertyId)
        .order('created_at', ascending: false);
    return (rows as List)
        .map(
          (e) => CaretakerInvite.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  RentalUnit _mapUnit(Map<String, dynamic> json) {
    final mediaRows = json['unit_media'] as List<dynamic>? ?? [];
    final media = mediaRows.map((raw) {
      final map = Map<String, dynamic>.from(raw as Map);
      final path = map['storage_path'] as String;
      final url = _client!.storage.from('unit-media').getPublicUrl(path);
      return UnitMedia.fromJson(map, publicUrl: url);
    }).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final activeCaretakers = <Map<String, dynamic>>[];
    final property = json['properties'];
    if (property is Map<String, dynamic>) {
      final links = property['property_caretakers'] as List<dynamic>? ?? [];
      for (final link in links) {
        final linkMap = Map<String, dynamic>.from(link as Map);
        if (linkMap['status'] == 'active') {
          activeCaretakers.add(linkMap);
        }
      }
      property['property_caretakers'] = activeCaretakers;
    }

    return RentalUnit.fromJson(json, media: media);
  }

  SupabaseClient _require() {
    final client = _client;
    if (client == null) {
      throw StateError(
        'Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY to .env.',
      );
    }
    return client;
  }
}

final listingsRepositoryProvider = Provider<ListingsRepository>((ref) {
  return ListingsRepository(ref.watch(supabaseClientProvider));
});

final estatesProvider = FutureProvider<List<NairobiEstate>>((ref) async {
  return ref.watch(listingsRepositoryProvider).fetchEstates();
});

final browseFiltersProvider =
    NotifierProvider<BrowseFiltersNotifier, BrowseFilters>(
  BrowseFiltersNotifier.new,
);

class BrowseFiltersNotifier extends Notifier<BrowseFilters> {
  @override
  BrowseFilters build() => const BrowseFilters();

  void setEstate(String? estateId) {
    state = state.copyWith(
      estateId: estateId,
      clearEstate: estateId == null,
    );
  }

  void setBedrooms(int? bedrooms) {
    state = state.copyWith(
      bedrooms: bedrooms,
      clearBedrooms: bedrooms == null,
    );
  }

  void setRentRange({int? minRent, int? maxRent}) {
    state = BrowseFilters(
      estateId: state.estateId,
      bedrooms: state.bedrooms,
      minRent: minRent,
      maxRent: maxRent,
    );
  }

  void reset() => state = const BrowseFilters();
}

final browseUnitsProvider = FutureProvider<List<RentalUnit>>((ref) async {
  final filters = ref.watch(browseFiltersProvider);
  return ref.watch(listingsRepositoryProvider).browseUnits(filters);
});

final unitDetailProvider =
    FutureProvider.family<RentalUnit?, String>((ref, unitId) async {
  return ref.watch(listingsRepositoryProvider).fetchUnit(unitId);
});
