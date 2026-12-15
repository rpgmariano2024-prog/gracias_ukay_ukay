import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/api_client.dart';
import 'auth_provider.dart';

final permissionProvider = FutureProvider.autoDispose<Set<String>>((ref) async {
  final authState = ref.watch(authProvider);
  final user = authState.asData?.value;

  if (user == null || !user.isActive) {
    return <String>{};
  }

  if (user.isOwner) {
    return <String>{
      'VIEW_PO',
      'RECEIVE_BALES',
      'VIEW_PRODUCT_MASTER',
      'VIEW_INVENTORY',
      'CREATE_TRANSACTION',
      'RESUME_TRANSACTION',
      'RECORD_PAYMENT',
      'CONFIRM_RELEASE',
      'VIEW_SALES_HISTORY',
      'PRINT_INVOICE',
    };
  }

  final response = await ApiClient.dio.get(
    '/rest/v1/user_permissions',
    queryParameters: {
      'select': 'permissions(permission_code)',
      'user_id': 'eq.${user.id}',
    },
  );

  final records = response.data as List<dynamic>;

  final permissions = <String>{};

  for (final record in records) {
    final permission = record['permissions'];

    if (permission is Map) {
      final code = permission['permission_code'];

      if (code is String) {
        permissions.add(code);
      }
    }
  }

  return permissions;
});
