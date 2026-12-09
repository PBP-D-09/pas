import '../../../../core/network/http_api_client.dart';

class CatalogRemoteDataSource {
  const CatalogRemoteDataSource(this.apiClient);

  final HttpApiClient apiClient;

  static const _prefix = '/api/v1/catalog/';

  Future<Object?> getTenants() {
    return apiClient.get('${_prefix}tenants/');
  }

  Future<Object?> getTenantCuisines() {
    return apiClient.get('${_prefix}tenant-cuisine/');
  }

  Future<Object?> getAllergenIngredients() {
    return apiClient.get('${_prefix}allergen-ingredient/');
  }

  Future<Object?> getMenuItems(int tenantId) {
    return apiClient.get('${_prefix}tenants/$tenantId/menu-item/');
  }

  Future<Object?> getMenuItem(int tenantId, String menuItemId) {
    return apiClient.get('${_prefix}tenants/$tenantId/menu-item/$menuItemId/');
  }

  Future<Object?> getMenuCategories(int tenantId) {
    return apiClient.get('${_prefix}tenants/$tenantId/menu-category/');
  }

  Future<Object?> getMenuCategory(int tenantId, int menuCategoryId) {
    return apiClient.get(
      '${_prefix}tenants/$tenantId/menu-category/$menuCategoryId/',
    );
  }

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

  Future<Object?> deleteMenuItem(String menuItemId, {required String token}) {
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
