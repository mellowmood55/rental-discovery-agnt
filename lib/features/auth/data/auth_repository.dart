import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../domain/models.dart';

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!AppConfig.hasSupabaseCredentials) return null;
  return Supabase.instance.client;
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return Stream.value(
      AuthState(AuthChangeEvent.initialSession, null),
    );
  }
  return client.auth.onAuthStateChange;
});

final sessionProvider = Provider<Session?>((ref) {
  final auth = ref.watch(authStateProvider);
  return auth.asData?.value.session ??
      ref.watch(supabaseClientProvider)?.auth.currentSession;
});

final profileProvider = FutureProvider<Profile?>((ref) async {
  final session = ref.watch(sessionProvider);
  final client = ref.watch(supabaseClientProvider);
  if (session == null || client == null) return null;

  final row = await client
      .from('profiles')
      .select()
      .eq('id', session.user.id)
      .maybeSingle();

  if (row == null) return null;
  return Profile.fromJson(Map<String, dynamic>.from(row));
});

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient? _client;

  Future<void> sendOtp(String phone) async {
    final client = _requireClient();
    await client.auth.signInWithOtp(phone: phone);
  }

  Future<AuthResponse> verifyOtp({
    required String phone,
    required String token,
  }) {
    final client = _requireClient();
    return client.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.sms,
    );
  }

  Future<void> completeProfile({
    required String fullName,
    required UserRole role,
  }) async {
    final client = _requireClient();
    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Not signed in');
    }
    if (role == UserRole.caretaker) {
      throw StateError(
        'Caretakers join via a landlord invite code, not self-signup.',
      );
    }
    await client.from('profiles').upsert({
      'id': userId,
      'full_name': fullName.trim(),
      'role': role.name,
      'phone': client.auth.currentUser?.phone ?? '',
    });
  }

  Future<void> updateName(String fullName) async {
    final client = _requireClient();
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Not signed in');
    await client.from('profiles').update({
      'full_name': fullName.trim(),
    }).eq('id', userId);
  }

  Future<void> signOut() async {
    final client = _requireClient();
    await client.auth.signOut();
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw StateError(
        'Supabase is not configured. Copy .env.example to .env and add your project keys.',
      );
    }
    return client;
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseClientProvider));
});
