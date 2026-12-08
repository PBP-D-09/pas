import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/accounts/presentation/pages/accounts_form_page.dart';
import '../../features/accounts/presentation/pages/accounts_history_page.dart';
import '../../features/accounts/presentation/pages/accounts_page.dart';
import '../../features/accounts/presentation/providers/accounts_provider.dart';
import '../../features/catalog/presentation/pages/catalog_page.dart';
import '../../features/landing/presentation/pages/landing_page.dart';
import '../../features/map/data/datasources/map_remote_data_source.dart';
import '../../features/map/data/repositories/map_repository_impl.dart';
import '../../features/map/domain/repositories/map_repository.dart';
import '../../features/map/presentation/pages/address_form_page.dart';
import '../../features/map/presentation/pages/addresses_page.dart';
import '../../features/map/presentation/pages/map_page.dart';
import '../../features/map/presentation/pages/tenant_location_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/reviews/presentation/pages/reviews_page.dart';
import '../navigation/home_shell.dart';
import '../network/http_api_client.dart';
import 'app_routes.dart';

class AppRouter {
  const AppRouter._();

  static GoRouter create(
    AccountsProvider accounts, {
    required HttpApiClient httpClient,
    required Future<String?> Function() readToken,
    MapRepository? mapRepository,
  }) => _create(
    accounts,
    httpClient: httpClient,
    readToken: readToken,
    mapRepository:
        mapRepository ??
        MapRepositoryImpl(
          MapRemoteDataSource(apiClient: httpClient, readToken: readToken),
        ),
  );

  static GoRouter _create(
    AccountsProvider accounts, {
    required HttpApiClient httpClient,
    required Future<String?> Function() readToken,
    required MapRepository mapRepository,
  }) => GoRouter(
    initialLocation: AppRoutes.landing,
    refreshListenable: accounts,
    onException: (_, _, router) => router.go(AppRoutes.landing),
    redirect: (_, state) {
      final path = state.uri.path;
      switch (path) {
        case '/accounts/register':
        case '/accounts/register/tenant':
          if (accounts.restoring ||
              accounts.signedIn ||
              accounts.sessionError != null) {
            return AppRoutes.accounts;
          }
        case '/accounts/edit':
          if (!accounts.signedIn || accounts.restoring) {
            return AppRoutes.accounts;
          }
        case '/accounts/history':
          if (!accounts.isCustomer || accounts.restoring) {
            return AppRoutes.accounts;
          }
      }
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          _branch(AppRoutes.landing, const LandingPage()),
          _branch(AppRoutes.catalog, CatalogPage(readToken: readToken)),
          _branch(AppRoutes.orders, const OrdersPage()),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.map,
                builder: (_, _) => MapPage(repository: mapRepository),
                routes: [
                  GoRoute(
                    path: 'addresses',
                    builder: (_, _) => AddressesPage(repository: mapRepository),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (_, _) =>
                            AddressFormPage(repository: mapRepository),
                      ),
                      GoRoute(
                        path: ':addressId/edit',
                        builder: (_, state) => AddressFormPage(
                          repository: mapRepository,
                          addressId: int.tryParse(
                            state.pathParameters['addressId']!,
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'tenant-location',
                    builder: (_, _) =>
                        TenantLocationPage(repository: mapRepository),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.reviews,
                builder: (_, _) => ReviewsPage(apiClient: httpClient),
                routes: [
                  GoRoute(
                    path: ':menuUuid',
                    name: AppRoutes.menuReviews,
                    builder: (_, state) {
                      final uuid = state.pathParameters['menuUuid']!;
                      return ReviewsPage(
                        key: ValueKey(uuid),
                        menuUuid: uuid,
                        apiClient: httpClient,
                        readToken: readToken,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.accounts,
                builder: (_, _) => const AccountsPage(),
                routes: [
                  GoRoute(
                    path: 'register',
                    builder: (_, _) => const AccountsFormPage(
                      mode: AccountsFormMode.customerRegistration,
                    ),
                  ),
                  GoRoute(
                    path: 'register/tenant',
                    builder: (_, _) => const AccountsFormPage(
                      mode: AccountsFormMode.tenantRegistration,
                    ),
                  ),
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) =>
                        const AccountsFormPage(mode: AccountsFormMode.edit),
                  ),
                  GoRoute(
                    path: 'history',
                    builder: (_, _) => const AccountsHistoryPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  static StatefulShellBranch _branch(String path, Widget page) =>
      StatefulShellBranch(
        routes: [GoRoute(path: path, builder: (_, _) => page)],
      );
}
