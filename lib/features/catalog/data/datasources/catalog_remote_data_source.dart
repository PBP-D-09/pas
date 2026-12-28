import '../../../../core/network/http_api_client.dart';

class CatalogRemoteDataSource {
  const CatalogRemoteDataSource({
    required this.apiClient,
    required this.readToken,
  });

  final HttpApiClient apiClient;
  final Future<String?> Function() readToken;

  static const _prefix = '/api/v1/catalog/';

  // Retrieves the token and rejects requests without one.
  Future<String> _requireToken() async {
    final token = await readToken();

    if (token == null || token.trim().isEmpty) {
      throw StateError('Authentication token is missing.');
    }

    return token;
  }

  // Authenticated GET request.
  Future<Object?> _authenticatedGet(String path) async {
    final token = await _requireToken();

    return apiClient.request(
      'GET',
      path,
      token: token,
    );
  }

  // Public GET requests (retain these as public if your Django
  // endpoints allow unauthenticated access).
  Future<Object?> getTenants() {
    return apiClient.get('${_prefix}tenants/');
  }

  Future<Object?> getTenantCuisines() {
    return apiClient.get('${_prefix}tenant-cuisine/');
  }

  Future<Object?> getAllergenIngredients() {
    return apiClient.get('${_prefix}allergen-ingredient/');
  }

  // Authenticated menu GET requests.
  Future<Object?> getMenuItems(int tenantId) {
    return _authenticatedGet(
      '${_prefix}tenants/$tenantId/menu-item/',
    );
  }

  Future<Object?> getMenuItem(int tenantId, String menuItemId) {
    return _authenticatedGet(
      '${_prefix}tenants/$tenantId/menu-item/$menuItemId/',
    );
  }

  Future<Object?> getMenuCategories(int tenantId) {
    return _authenticatedGet(
      '${_prefix}tenants/$tenantId/menu-category/',
    );
  }

  Future<Object?> getMenuCategory(int tenantId, int menuCategoryId) {
    return _authenticatedGet(
      '${_prefix}tenants/$tenantId/menu-category/$menuCategoryId/',
    );
  }

  // Create operations.
  Future<Object?> createMenuItem(
    Map<String, Object?> data, {
    required String token,
  }) {
    return apiClient.request(
      'POST',
      '${_prefix}tenants/menu-item/save/',
      token: token,
      body: data,
    );
  }

  Future<Object?> createMenuCategory(
    Map<String, Object?> data, {
    required String token,
  }) {
    return apiClient.request(
      'POST',
      '${_prefix}tenants/menu-category/save/',
      token: token,
      body: data,
    );
  }

  // Update operations.
  Future<Object?> updateMenuItem(
    String menuItemId,
    Map<String, Object?> data, {
    required String token,
  }) {
    return apiClient.request(
      'PATCH',
      '${_prefix}tenants/menu-item/$menuItemId/save/',
      token: token,
      body: data,
    );
  }

  Future<Object?> updateMenuCategory(
    int menuCategoryId,
    Map<String, Object?> data, {
    required String token,
  }) {
    return apiClient.request(
      'PATCH',
      '${_prefix}tenants/menu-category/$menuCategoryId/save/',
      token: token,
      body: data,
    );
  }

  // Delete operations.
  Future<Object?> deleteMenuItem(
    String menuItemId, {
    required String token,
  }) {
    return apiClient.request(
      'DELETE',
      '${_prefix}tenants/menu-item/$menuItemId/delete/',
      token: token,
    );
  }

  Future<Object?> deleteMenuCategory(
    int menuCategoryId, {
    required String token,
  }) {
    return apiClient.request(
      'DELETE',
      '${_prefix}tenants/menu-category/$menuCategoryId/delete/',
      token: token,
    );
  }
}