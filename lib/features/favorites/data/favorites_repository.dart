import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/data/auth_repository.dart';
import '../../auth/domain/models.dart';
import '../../seeker_browse/data/listings_repository.dart';

class FavoritesRepository {
  FavoritesRepository(this._client);

  final SupabaseClient? _client;

  Future<Set<String>> fetchFavoriteUnitIds(String seekerId) async {
    final client = _require();
    final rows = await client
        .from('favorites')
        .select('unit_id')
        .eq('seeker_id', seekerId);
    return (rows as List)
        .map((e) => (e as Map)['unit_id'] as String)
        .toSet();
  }

  Future<List<RentalUnit>> fetchFavoriteUnits(String seekerId) async {
    final client = _require();
    final rows = await client
        .from('favorites')
        .select('unit_id')
        .eq('seeker_id', seekerId);
    final ids = (rows as List)
        .map((e) => (e as Map)['unit_id'] as String)
        .toList();
    if (ids.isEmpty) return [];

    final listings = ListingsRepository(client);
    final units = <RentalUnit>[];
    for (final id in ids) {
      final unit = await listings.fetchUnit(id);
      if (unit != null) units.add(unit);
    }
    return units;
  }

  Future<void> add(String seekerId, String unitId) async {
    final client = _require();
    await client.from('favorites').upsert({
      'seeker_id': seekerId,
      'unit_id': unitId,
    });
  }

  Future<void> remove(String seekerId, String unitId) async {
    final client = _require();
    await client
        .from('favorites')
        .delete()
        .eq('seeker_id', seekerId)
        .eq('unit_id', unitId);
  }

  SupabaseClient _require() {
    final client = _client;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    return client;
  }
}

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  return FavoritesRepository(ref.watch(supabaseClientProvider));
});

final favoriteIdsProvider = FutureProvider<Set<String>>((ref) async {
  final profile = await ref.watch(profileProvider.future);
  if (profile == null) return {};
  return ref.watch(favoritesRepositoryProvider).fetchFavoriteUnitIds(profile.id);
});

final favoriteUnitsProvider = FutureProvider<List<RentalUnit>>((ref) async {
  final profile = await ref.watch(profileProvider.future);
  if (profile == null) return [];
  return ref.watch(favoritesRepositoryProvider).fetchFavoriteUnits(profile.id);
});

class ReportsRepository {
  ReportsRepository(this._client);

  final SupabaseClient? _client;

  Future<void> submit({
    required String unitId,
    required ReportReason reason,
    required String notes,
  }) async {
    final client = _client;
    if (client == null) throw StateError('Supabase is not configured.');
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Not signed in');

    await client.from('listing_reports').insert({
      'reporter_id': userId,
      'unit_id': unitId,
      'reason': reason.dbValue,
      'notes': notes.trim(),
    });
  }
}

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(ref.watch(supabaseClientProvider));
});
