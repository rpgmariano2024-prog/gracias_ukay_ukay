import '../../domain/entities/correct_receiving.dart';

class CorrectReceivingModel {
  static Map<String, dynamic> toJson(CorrectReceiving correction) {
    return {
      'p_request_id': correction.requestId,
      'p_purchase_order_item_id': correction.purchaseOrderItemId,
      'p_expected_qty': correction.expectedQty,
      'p_corrected_qty': correction.correctedQty,
      'p_void_bale_ids': correction.voidBaleIds,
      'p_reason': correction.reason.trim(),
    };
  }
}
