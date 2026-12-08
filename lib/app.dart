import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/network/http_api_client.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';

import 'features/accounts/data/datasources/accounts_local_data_source.dart';
import 'features/accounts/data/datasources/accounts_remote_data_source.dart';
import 'features/accounts/data/repositories/accounts_repository_impl.dart';
import 'features/accounts/domain/repositories/accounts_repository.dart';
import 'features/accounts/presentation/providers/accounts_provider.dart';

import 'features/catalog/catalog_dependencies.dart';
import 'features/catalog/presentation/providers/fetch_provider.dart';
import 'features/catalog/presentation/providers/manage_provider.dart';

import 'features/orders/data/datasources/orders_remote_data_source.dart';
import 'features/orders/data/repositories/orders_repository_impl.dart';
import 'features/orders/domain/repositories/orders_repository.dart';

class SustainaBowlApp extends StatefulWidget {
  const SustainaBowlApp({
    super.key,
    this.accountsRepository,
    this.httpClient,
  });

  final AccountsRepository? accountsRepository;
  final HttpApiClient? httpClient;

  @override
  State<SustainaBowlApp> createState() => _SustainaBowlAppState();
}

class _SustainaBowlAppState extends State<SustainaBowlApp> {
  late final HttpApiClient _httpClient;

  late final AccountsProvider _accounts;
  late final CatalogFetchProvider _catalogFetch;
  late final CatalogManageProvider _catalogManage;

  late final OrdersRepository _ordersRepository;

  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    // HTTP client
    _httpClient = widget.httpClient ?? const HttpApiClient();

    // Session storage
    final sessionStorage = AccountsLocalDataSource(
      baseUrl: _httpClient.baseUrl,
      storage: const FlutterSecureStorage(),
    );

    // Accounts
    _accounts = AccountsProvider(
      widget.accountsRepository ??
          AccountsRepositoryImpl(
            AccountsRemoteDataSource(_httpClient),
            sessionStorage,
          ),
    );

    // Catalog
    final catalogProviders =
        CatalogDependencies.create(_httpClient);

    _catalogFetch = catalogProviders.fetchProvider;
    _catalogManage = catalogProviders.manageProvider;

    // Orders (keranjang & pesanan pelanggan, memakai token sesi Accounts)
    _ordersRepository = OrdersRepositoryImpl(
      remoteDataSource: OrdersRemoteDataSource(
        apiClient: _httpClient,
        readToken: sessionStorage.readToken,
      ),
    );

    // Router
    _router = AppRouter.create(
      _accounts,
      httpClient: _httpClient,
      readToken: sessionStorage.readToken,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_accounts.restore());
    });
  }

  @override
  void dispose() {
    _router.dispose();
    _accounts.dispose();
    _catalogFetch.dispose();
    _catalogManage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: _accounts),
      ChangeNotifierProvider.value(value: _catalogFetch),
      ChangeNotifierProvider.value(value: _catalogManage),
      Provider<OrdersRepository>.value(value: _ordersRepository),
    ],
    child: MaterialApp.router(
      title: 'SustainaBowl',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    ),
  );
}