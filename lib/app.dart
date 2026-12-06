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

class SustainaBowlApp extends StatefulWidget {
  const SustainaBowlApp({super.key, this.accountsRepository, this.httpClient});

  final AccountsRepository? accountsRepository;
  final HttpApiClient? httpClient;

  @override
  State<SustainaBowlApp> createState() => _SustainaBowlAppState();
}

class _SustainaBowlAppState extends State<SustainaBowlApp> {
  late final AccountsProvider _accounts;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final httpClient = widget.httpClient ?? const HttpApiClient();
    final sessionStorage = AccountsLocalDataSource(
      baseUrl: httpClient.baseUrl,
      storage: const FlutterSecureStorage(),
    );
    _accounts = AccountsProvider(
      widget.accountsRepository ??
          AccountsRepositoryImpl(
            AccountsRemoteDataSource(httpClient),
            sessionStorage,
          ),
    );
    _router = AppRouter.create(
      _accounts,
      httpClient: httpClient,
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: _accounts,
    child: MaterialApp.router(
      title: 'SustainaBowl',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    ),
  );
}
