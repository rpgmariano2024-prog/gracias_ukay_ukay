import '../../../../core/config/api_client.dart';

import '../../domain/entities/create_purchase_order.dart';
import '../../domain/entities/purchase_order_details.dart';
import '../../domain/entities/edit_purchase_order.dart';
import '../../domain/entities/edit_purchase_order_items.dart';
import '../../domain/entities/correct_receiving.dart';
import '../../domain/entities/eligible_bale.dart';
import '../../domain/entities/receive_purchase_order_item.dart';

import '../models/purchase_order_model.dart';
import '../models/create_purchase_order_model.dart';
import '../models/purchase_order_details_model.dart';
import '../models/edit_purchase_order_model.dart';
import '../models/edit_purchase_order_items_model.dart';
import '../models/correct_receiving_model.dart';
import '../models/eligible_bale_model.dart';
import '../models/receive_purchase_order_item_model.dart';

class PurchaseOrderRemoteDataSource {
  final _dio = ApiClient.dio;

  Future<List<PurchaseOrderModel>> getPurchaseOrders({
    required bool isOwner,
  }) async {
    final response = await _dio.get(
      '/rest/v1/purchase_orders',
      queryParameters: {
        'select': isOwner
            ? '*,purchase_order_items_view(id,qty_ordered),purchase_order_costs(total_purchase_cost)'
            : '*,purchase_order_items_view(id,qty_ordered)',
        'order': 'created_at.desc',
      },
    );

    final data = response.data as List<dynamic>;
    final orders = <PurchaseOrderModel>[];

    for (final row in data) {
      final json = Map<String, dynamic>.from(row as Map);

      final items = json['purchase_order_items_view'] as List<dynamic>;

      int totalOrdered = 0;
      int totalReceived = 0;

      for (final item in items) {
        totalOrdered += (item['qty_ordered'] as num?)?.toInt() ?? 0;

        final receivedResponse = await _dio.post(
          '/rest/v1/rpc/get_received_quantity',
          data: {'p_purchase_order_item_id': item['id']},
        );

        totalReceived += (receivedResponse.data as num).toInt();
      }

      final cost = json['purchase_order_costs'];

      json['total_ordered'] = isOwner ? totalOrdered : null;

      json['total_received'] = totalReceived;

      json['total_purchase_cost'] = isOwner && cost is Map
          ? cost['total_purchase_cost']
          : null;

      orders.add(PurchaseOrderModel.fromJson(json));
    }

    return orders;
  }

  Future<PurchaseOrderDetails> getPurchaseOrderDetails({
    required String purchaseOrderId,
    required bool isOwner,
  }) async {
    final response = await _dio.get(
      '/rest/v1/purchase_orders',
      queryParameters: {
        'id': 'eq.$purchaseOrderId',
        'select': isOwner
            ? '*,purchase_order_items_view(id,product_id,description,qty_ordered,products(brand,mat_code)),purchase_order_costs(total_purchase_cost)'
            : '*,purchase_order_items_view(id,product_id,description,qty_ordered,products(brand,mat_code))',
      },
    );

    final records = response.data as List<dynamic>;

    if (records.isEmpty) {
      throw StateError('Purchase order not found.');
    }

    final data = Map<String, dynamic>.from(records.first as Map);

    final rawItems = data['purchase_order_items_view'] as List<dynamic>;

    final items = <Map<String, dynamic>>[];

    int totalOrdered = 0;
    int totalReceived = 0;

    for (final rawItem in rawItems) {
      final item = Map<String, dynamic>.from(rawItem as Map);

      final product = Map<String, dynamic>.from(item['products'] as Map);

      final receivedResponse = await _dio.post(
        '/rest/v1/rpc/get_received_quantity',
        data: {'p_purchase_order_item_id': item['id']},
      );

      final qtyOrdered = (item['qty_ordered'] as num?)?.toInt();

      final qtyReceived = (receivedResponse.data as num).toInt();

      totalOrdered += qtyOrdered ?? 0;
      totalReceived += qtyReceived;

      items.add({
        'id': item['id'],
        'product_id': item['product_id'],
        'brand': product['brand'],
        'mat_code': product['mat_code'],
        'description': item['description'],
        'qty_ordered': isOwner ? qtyOrdered : null,
        'qty_received': qtyReceived,
      });
    }

    data['items'] = items;

    data['total_ordered'] = isOwner ? totalOrdered : null;

    data['total_received'] = totalReceived;

    final itemIds = items.map((item) => item['id'] as String).toList();

    bool hasReceivingHistory = false;

    if (itemIds.isNotEmpty) {
      final historyResponse = await _dio.get(
        '/rest/v1/receiving_records',
        queryParameters: {
          'select': 'id',
          'purchase_order_item_id': 'in.(${itemIds.join(',')})',
          'limit': 1,
        },
      );

      final historyRecords = historyResponse.data as List<dynamic>;

      hasReceivingHistory = historyRecords.isNotEmpty;
    }
    data['has_receiving_history'] = hasReceivingHistory;
    if (isOwner) {
      final cost = data['purchase_order_costs'];

      data['total_purchase_cost'] = cost is Map
          ? cost['total_purchase_cost']
          : null;
    } else {
      data['total_purchase_cost'] = null;
    }

    final completionResponse = await _dio.post(
      '/rest/v1/rpc/is_purchase_order_complete',
      data: {'p_purchase_order_id': purchaseOrderId},
    );

    data['is_complete'] = completionResponse.data as bool;

    return PurchaseOrderDetailsModel.fromJson(data);
  }

  Future<String> createPurchaseOrder(CreatePurchaseOrder order) async {
    final response = await _dio.post(
      '/rest/v1/rpc/create_purchase_order',
      data: CreatePurchaseOrderModel.toJson(order),
    );

    final result = response.data;

    if (result is! Map ||
        result['success'] != true ||
        result['po_number'] is! String) {
      throw const FormatException('Invalid purchase order response.');
    }

    return result['po_number'] as String;
  }

  Future<void> editPurchaseOrder(EditPurchaseOrder order) async {
    final response = await _dio.post(
      '/rest/v1/rpc/edit_purchase_order',
      data: EditPurchaseOrderModel.toJson(order),
    );

    final result = response.data;

    if (result is! Map || result['success'] != true) {
      throw const FormatException('Invalid edit purchase order response.');
    }
  }

  Future<void> editPurchaseOrderItems(EditPurchaseOrderItems order) async {
    final response = await _dio.post(
      '/rest/v1/rpc/edit_purchase_order_items',
      data: EditPurchaseOrderItemsModel.toJson(order),
    );

    final result = response.data;

    if (result is! Map || result['success'] != true) {
      throw const FormatException(
        'Invalid edit purchase order items response.',
      );
    }
  }

  Future<void> correctReceiving(CorrectReceiving correction) async {
    final response = await _dio.post(
      '/rest/v1/rpc/correct_receiving',
      data: CorrectReceivingModel.toJson(correction),
    );

    final result = response.data;

    if (result is! Map || result['success'] != true) {
      throw const FormatException('Invalid receiving correction response.');
    }
  }

  Future<List<EligibleBale>> getEligibleBales({
    required String purchaseOrderItemId,
  }) async {
    final response = await _dio.get(
      '/rest/v1/bales',
      queryParameters: {
        'select':
            'id,bale_code,status,selling_price,'
            'receiving_records!inner(purchase_order_item_id)',
        'receiving_records.purchase_order_item_id': 'eq.$purchaseOrderItemId',
        'status': 'in.(UNPRICED,AVAILABLE)',
        'order': 'bale_code.asc',
      },
    );

    final records = response.data as List<dynamic>;

    return records.map((record) {
      return EligibleBaleModel.fromJson(
        Map<String, dynamic>.from(record as Map),
      );
    }).toList();
  }

  Future<void> receivePurchaseOrderItem(ReceivePurchaseOrderItem item) async {
    final response = await _dio.post(
      '/rest/v1/rpc/receive_purchase_order_item',
      data: ReceivePurchaseOrderItemModel.toJson(item),
    );

    final result = response.data;

    if (result is! Map || result['success'] != true) {
      throw const FormatException('Invalid receiving response.');
    }
  }
}
