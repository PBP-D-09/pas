import '../../core/network/http_api_client.dart';

import 'data/datasources/catalog_remote_data_source.dart';
import 'data/repositories/catalog_repository_impl.dart';

import 'domain/usecases/get_catalog.dart';
import 'domain/usecases/manage_catalog.dart';

import 'presentation/providers/fetch_provider.dart';
import 'presentation/providers/manage_provider.dart';

class CatalogProviderSet {
  const CatalogProviderSet({
    required this.fetchProvider,
    required this.manageProvider,
  });

  final CatalogFetchProvider fetchProvider;
  final CatalogManageProvider manageProvider;
}

class CatalogDependencies {
  const CatalogDependencies._();

  static CatalogProviderSet create(
    HttpApiClient httpClient, {
    required Future<String?> Function() readToken,
  }) {
    final repository = CatalogRepositoryImpl(
      CatalogRemoteDataSource(
        apiClient: httpClient,
        readToken: readToken,
      ),
    );

    return CatalogProviderSet(
      fetchProvider: CatalogFetchProvider(
        getTenants: GetTenants(repository),
        getTenantCuisines: GetTenantCuisines(repository),
        getAllergenIngredients: GetAllergenIngredients(repository),
        getMenuItems: GetMenuItems(repository),
        getMenuItem: GetMenuItem(repository),
        getMenuCategories: GetMenuCategories(repository),
        getMenuCategory: GetMenuCategory(repository),
      ),
      manageProvider: CatalogManageProvider(
        createMenuItem: CreateMenuItem(repository),
        updateMenuItem: UpdateMenuItem(repository),
        createMenuCategory: CreateMenuCategory(repository),
        updateMenuCategory: UpdateMenuCategory(repository),
        deleteMenuItem: DeleteMenuItem(repository),
        deleteMenuCategory: DeleteMenuCategory(repository),
      ),
    );
  }
}
