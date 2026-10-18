import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../auth/providers/auth_provider.dart';

class ProfileModel {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final String role;

  const ProfileModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatarUrl,
    required this.role,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> j) => ProfileModel(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String,
        email: j['email'] as String,
        phone: j['phone'] as String?,
        avatarUrl: j['avatarUrl'] as String?,
        role: j['role'] as String? ?? 'CUSTOMER',
      );
}

final profileProvider =
    AsyncNotifierProvider<ProfileNotifier, ProfileModel>(ProfileNotifier.new);

class ProfileNotifier extends AsyncNotifier<ProfileModel> {
  @override
  Future<ProfileModel> build() async {
    // Waits for the sign-in state and reloads whenever the user signs in or out.
    final user = await ref.watch(authProvider.future);
    if (user == null) throw 'Please sign in to see your profile.';
    return _fetch();
  }

  Future<ProfileModel> _fetch() async {
    final res = await ApiClient.dio.get(ApiConstants.profile);
    return ProfileModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> updateProfile({
    required String name,
    String? phone,
    String? avatarUrl,
  }) async {
    final res = await ApiClient.dio.put(ApiConstants.profile, data: {
      'name': name,
      'phone': phone ?? '',
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
    });
    state = AsyncValue.data(ProfileModel.fromJson(res.data as Map<String, dynamic>));
  }
}
