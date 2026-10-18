import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/address_model.dart';
import '../../auth/providers/auth_provider.dart';

final addressProvider =
    AsyncNotifierProvider<AddressNotifier, List<AddressModel>>(AddressNotifier.new);

class AddressNotifier extends AsyncNotifier<List<AddressModel>> {
  @override
  Future<List<AddressModel>> build() async {
    // Waits for the sign-in state and reloads whenever the user signs in or out.
    final user = await ref.watch(authProvider.future);
    if (user == null) return [];
    return _fetch();
  }

  Future<List<AddressModel>> _fetch() async {
    final res = await ApiClient.dio.get(ApiConstants.addresses);
    return (res.data as List)
        .map((e) => AddressModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<AddressModel> create(Map<String, dynamic> body) async {
    final res = await ApiClient.dio.post(ApiConstants.addresses, data: body);
    await refresh();
    return AddressModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> updateAddress(int id, Map<String, dynamic> body) async {
    await ApiClient.dio.put('${ApiConstants.addresses}/$id', data: body);
    await refresh();
  }

  Future<void> remove(int id) async {
    await ApiClient.dio.delete('${ApiConstants.addresses}/$id');
    await refresh();
  }

  Future<void> setDefault(int id) async {
    await ApiClient.dio.put('${ApiConstants.addresses}/$id/default');
    await refresh();
  }
}
