import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/http_api_client.dart';
import '../../domain/entities/order_history.dart';

/// Endpoint DRF modul Orders di web Django (`/api/v1/orders/`).
///
/// Semua endpoint khusus pelanggan, jadi setiap permintaan membawa token sesi
/// dari modul Accounts lewat [readToken].
class OrdersRemoteDataSource {
  const OrdersRemoteDataSource({required this.apiClient, this.readToken});

  static const basePath = '/api/v1/orders/';

  final HttpApiClient apiClient;
  final Future<String?> Function()? readToken;

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final token = await readToken?.call();
    if (token == null || token.isEmpty) {
      throw const AppFailure(
        'Log in with a customer account to continue.',
        statusCode: 401,
      );
    }
    return apiClient.request(method, path, token: token, body: body);
  }

  Future<Object?> getCart() => _send('GET', '${basePath}cart/');

  Future<Object?> addCartItem(String menuItemId, int quantity) {
    return _send(
      'POST',
      '${basePath}cart/items/',
      body: {'menu_item_id': menuItemId, 'quantity': quantity},
    );
  }

  Future<Object?> updateCartItem(String itemId, int quantity) {
    return _send(
      'PATCH',
      '${basePath}cart/items/${_segment(itemId)}/',
      body: {'quantity': quantity},
    );
  }

  Future<Object?> deleteCartItem(String itemId) {
    return _send('DELETE', '${basePath}cart/items/${_segment(itemId)}/');
  }

  Future<Object?> getCheckout() => _send('GET', '${basePath}checkout/');

  Future<Object?> postCheckout({
    required int addressId,
    required String packagingType,
    required String deliveryNotes,
  }) {
    return _send(
      'POST',
      '${basePath}checkout/',
      body: {
        'address_id': addressId,
        'packaging_type': packagingType,
        'delivery_notes': deliveryNotes,
      },
    );
  }

  Future<Object?> getOrders(OrderFilter filter) {
    final query = <String, String>{
      if (filter.status != 'all') 'status': filter.status,
      if (filter.dateRange != 'all') 'date_range': filter.dateRange,
      if (filter.dateRange == 'custom' && filter.startDate != null)
        'start_date': _date(filter.startDate!),
      if (filter.dateRange == 'custom' && filter.endDate != null)
        'end_date': _date(filter.endDate!),
    };
    final suffix = query.isEmpty ? '' : '?${Uri(queryParameters: query).query}';
    return _send('GET', '$basePath$suffix');
  }

  Future<Object?> cancelOrder(String orderId) {
    return _send('POST', '$basePath${_segment(orderId)}/cancel/');
  }

  Future<Object?> updateOrderNote(String orderId, String deliveryNotes) {
    return _send(
      'PATCH',
      '$basePath${_segment(orderId)}/note/',
      body: {'delivery_notes': deliveryNotes},
    );
  }

  Future<Object?> reorder(String orderId) {
    return _send('POST', '$basePath${_segment(orderId)}/reorder/');
  }

  static String _segment(String value) => Uri.encodeComponent(value);

  static String _date(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)}';
  }
}
