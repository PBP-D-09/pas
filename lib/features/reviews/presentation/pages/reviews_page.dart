import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/http_api_client.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../accounts/domain/entities/account.dart';
import '../../../accounts/presentation/providers/accounts_provider.dart';
import '../../data/datasources/reviews_remote_data_source.dart';
import '../../data/repositories/reviews_repository_impl.dart';
import '../../domain/entities/review.dart';
import '../../domain/usecases/get_reviews.dart';
import '../providers/reviews_provider.dart';
import '../widgets/review_form.dart';
import '../widgets/reviews_widgets.dart';

class ReviewsPage extends StatelessWidget {
  const ReviewsPage({
    super.key,
    this.menuUuid,
    this.provider,
    this.apiClient = const HttpApiClient(),
    this.readToken,
  });

  final String? menuUuid;
  final ReviewsProvider? provider;
  final HttpApiClient apiClient;
  final Future<String?> Function()? readToken;

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  @override
  Widget build(BuildContext context) {
    final account = context.select<AccountsProvider?, Account?>(
      (accounts) => accounts?.restoring == false ? accounts?.account : null,
    );
    final accounts = context.read<AccountsProvider?>();
    final body = _ReviewsPageBody(menuUuid: menuUuid, account: account);
    final suppliedProvider = provider;
    if (suppliedProvider != null) {
      return ChangeNotifierProvider.value(value: suppliedProvider, child: body);
    }
    if (menuUuid != null && !_uuid.hasMatch(menuUuid!)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reviews')),
        body: const Center(child: Text('Menu tidak ditemukan.')),
      );
    }
    return ChangeNotifierProvider<ReviewsProvider>(
      key: ValueKey((menuUuid, account?.id, account?.role)),
      create: (_) {
        final repository = ReviewsRepositoryImpl(
          remoteDataSource: ReviewsRemoteDataSource(
            apiClient: apiClient,
            readToken: account == null
                ? null
                : () async {
                    final token = await readToken?.call();
                    if (!identical(account, accounts?.account)) {
                      throw const AppFailure(
                        'Sesi berubah. Muat ulang halaman Reviews.',
                      );
                    }
                    return token;
                  },
          ),
        );
        return ReviewsProvider(getReviews: GetReviews(repository))
          ..load(menuUuid);
      },
      child: body,
    );
  }
}

class _ReviewsPageBody extends StatelessWidget {
  const _ReviewsPageBody({required this.menuUuid, required this.account});

  final String? menuUuid;
  final Account? account;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReviewsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Reviews')),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, ReviewsProvider provider) {
    if (provider.isLoading && provider.data == null && provider.menus == null) {
      return const ReviewsLoadingState();
    }
    if (provider.errorMessage case final message?) {
      return ReviewsErrorState(
        message: message,
        onRetry: () => provider.retry(menuUuid),
      );
    }
    if (provider.needsMenuUuid) {
      final result = provider.menus;
      if (result == null) return const ReviewsLoadingState();
      return RefreshIndicator(
        onRefresh: () => provider.load(null),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('Pilih menu', style: Theme.of(context).textTheme.titleLarge),
            if (result.menus.isEmpty)
              const ListTile(title: Text('Belum ada menu tersedia.')),
            for (final menu in result.menus)
              Card(
                child: ListTile(
                  title: Text(menu.name),
                  subtitle: menu.tenant.isEmpty ? null : Text(menu.tenant),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.goNamed(
                    AppRoutes.menuReviews,
                    pathParameters: {'menuUuid': menu.uuid},
                  ),
                ),
              ),
            if (result.previous != null || result.next != null)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: result.previous == null || provider.isLoading
                        ? null
                        : () => provider.load(null, page: result.previous!),
                    child: const Text('Sebelumnya'),
                  ),
                  TextButton(
                    onPressed: result.next == null || provider.isLoading
                        ? null
                        : () => provider.load(null, page: result.next!),
                    child: const Text('Berikutnya'),
                  ),
                ],
              ),
          ],
        ),
      );
    }

    final data = provider.data;
    if (data == null) return const ReviewsLoadingState();
    final busy = provider.isLoading || provider.isSaving;

    return RefreshIndicator(
      onRefresh: () async {
        if (!provider.isSaving) await provider.load(menuUuid);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          ReviewsMenuCard(menu: data.menu),
          const SizedBox(height: 24),
          Text(
            'Customer Reviews',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (account?.role == AccountRole.customer)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: busy ? null : () => _openForm(context, provider),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Tulis review'),
              ),
            )
          else if (account == null && GoRouter.maybeOf(context) != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => context.go(AppRoutes.accounts),
                child: const Text('Masuk untuk menulis review'),
              ),
            ),
          const SizedBox(height: 12),
          ReviewsSummaryCard(summary: data.summary),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Review pelanggan (${data.pagination.count})',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton.icon(
                onPressed: busy ? null : () => _filter(context, provider),
                icon: const Icon(Icons.filter_list),
                label: const Text('Filter'),
              ),
            ],
          ),
          if (provider.isLoading) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          if (data.reviews.isEmpty)
            if (provider.filters.isEmpty || data.summary.total == 0)
              const ReviewsEmptyState()
            else
              const Center(
                child: Text('Tidak ada review yang cocok dengan filter.'),
              )
          else
            for (final review in data.reviews) ...[
              ReviewCard(
                key: ValueKey(review.id),
                review: review,
                onHelpful: !busy && account != null
                    ? () => _runAction(
                        context,
                        () => provider.helpful(data.menu.uuid, review.id),
                      )
                    : null,
                onEdit:
                    !busy &&
                        review.isMine &&
                        account?.role == AccountRole.customer
                    ? () => _openForm(context, provider, review: review)
                    : null,
                onDelete: !busy && review.isMine && account != null
                    ? () => _delete(context, provider, review)
                    : null,
              ),
              const SizedBox(height: 12),
            ],
          if (data.pagination.next case final next?)
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => provider.loadMore(data.menu.uuid, next),
              child: const Text('Muat lebih banyak'),
            ),
        ],
      ),
    );
  }

  Future<void> _filter(BuildContext context, ReviewsProvider provider) async {
    final filters = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => ReviewFiltersDialog(filters: provider.filters),
    );
    if (context.mounted && filters != null) {
      await provider.load(menuUuid, newFilters: filters);
    }
  }

  void _openForm(
    BuildContext context,
    ReviewsProvider provider, {
    Review? review,
  }) {
    final uuid = provider.data!.menu.uuid;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReviewForm(
        review: review,
        onSave: (draft) => provider.save(uuid, draft, reviewId: review?.id),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    ReviewsProvider provider,
    Review review,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus review?'),
        content: const Text('Review akan dihapus dari menu ini.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (context.mounted && confirmed == true) {
      await _runAction(
        context,
        () => provider.delete(review.menuUuid, review.id),
      );
    }
  }

  Future<void> _runAction(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}
