import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../seeker_browse/data/listings_repository.dart';
import '../data/auth_repository.dart';
import '../domain/models.dart';

class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final _phoneController = TextEditingController(text: '07');
  final _otpController = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String? _error;
  String? _normalizedPhone;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!AppConfig.hasSupabaseCredentials) {
        throw StateError(
          'Add your Supabase URL and anon key to .env before signing in.',
        );
      }
      final phone = normalizeKenyanPhone(_phoneController.text.trim());
      await ref.read(authRepositoryProvider).sendOtp(phone);
      setState(() {
        _otpSent = true;
        _normalizedPhone = phone;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).verifyOtp(
            phone: _normalizedPhone!,
            token: _otpController.text.trim(),
          );
      ref.invalidate(profileProvider);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            Text(
              'NyumbaFind',
              style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(
                    fontSize: 36,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Discover vacant apartments in Nairobi. Talk to verified landlords and caretakers — no agencies.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.ink.withValues(alpha: 0.75),
                  ),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.mist,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Agencies and brokers are not allowed. Listings come from landlords, with optional caretakers they invite.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              enabled: !_otpSent,
              decoration: const InputDecoration(
                labelText: 'Phone (Safaricom / Airtel)',
                hintText: '07XXXXXXXX',
              ),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'SMS code'),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : (_otpSent ? _verifyOtp : _sendOtp),
              child: _loading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_otpSent ? 'Verify and continue' : 'Send SMS code'),
            ),
            if (_otpSent)
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _otpSent = false;
                          _otpController.clear();
                        }),
                child: const Text('Change phone number'),
              ),
          ],
        ),
      ),
    );
  }
}

class RoleSetupScreen extends ConsumerStatefulWidget {
  const RoleSetupScreen({super.key});

  @override
  ConsumerState<RoleSetupScreen> createState() => _RoleSetupScreenState();
}

class _RoleSetupScreenState extends ConsumerState<RoleSetupScreen> {
  final _nameController = TextEditingController();
  final _inviteController = TextEditingController();
  String _path = 'seeker';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _inviteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        throw StateError('Enter your name');
      }

      if (_path == 'caretaker') {
        final code = _inviteController.text.trim();
        if (code.isEmpty) {
          throw StateError('Enter the landlord invite code');
        }
        await ref.read(authRepositoryProvider).updateName(name);
        await ref
            .read(listingsRepositoryProvider)
            .acceptCaretakerInvite(code);
      } else {
        await ref.read(authRepositoryProvider).completeProfile(
              fullName: name,
              role: _path == 'landlord' ? UserRole.landlord : UserRole.seeker,
            );
      }
      ref.invalidate(profileProvider);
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
      appBar: AppBar(title: const Text('Set up your account')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Full name'),
          ),
          const SizedBox(height: 24),
          Text('I am a…', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'seeker', label: Text('Seeker')),
              ButtonSegment(value: 'landlord', label: Text('Landlord')),
              ButtonSegment(value: 'caretaker', label: Text('Caretaker')),
            ],
            selected: {_path},
            onSelectionChanged: (value) {
              setState(() => _path = value.first);
            },
          ),
          const SizedBox(height: 16),
          if (_path == 'caretaker') ...[
            Text(
              'Caretakers must be invited by a landlord. Enter the invite code they shared with you.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _inviteController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Invite code',
                hintText: 'ABCD1234',
              ),
            ),
          ] else if (_path == 'landlord') ...[
            Text(
              'You can list properties and invite caretakers. Agencies cannot register.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ] else ...[
            Text(
              'Browse vacant Nairobi units and contact landlords or caretakers directly.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Continue'),
          ),
        ],
      ),
    );
  }
}
