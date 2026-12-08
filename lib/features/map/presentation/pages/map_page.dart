import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../accounts/domain/entities/account.dart';
import '../../../accounts/presentation/providers/accounts_provider.dart';
import '../../domain/entities/tenant_location.dart';
import '../../domain/repositories/map_repository.dart';
import '../providers/map_provider.dart';
import '../widgets/map_widgets.dart';

/// Peta tenan publik: semua orang bisa melihat lokasi tenan dan memfilternya.
/// Pelanggan mendapat akses ke alamat pengiriman, tenant ke lokasi usahanya.
class MapPage extends StatelessWidget {
  const MapPage({super.key, required this.repository});

  final MapRepository repository;

  @override
  Widget build(BuildContext context) {
    final account = context.select<AccountsProvider?, Account?>(
      (accounts) => accounts?.restoring == false ? accounts?.account : null,
    );
    return ChangeNotifierProvider<MapProvider>(
      // Muat ulang saat login/logout: nomor telepon tenan hanya untuk
      // pengguna yang login, dan alamat utama hanya untuk pelanggan.
      key: ValueKey((account?.id, account?.role)),
      create: (_) => MapProvider(
        repository,
        loadDefaultAddress: account?.role == AccountRole.customer,
      )..start(),
      child: _MapView(account: account),
    );
  }
}

class _MapView extends StatefulWidget {
  const _MapView({required this.account});

  final Account? account;

  @override
  State<_MapView> createState() => _MapViewState();
}

class _MapViewState extends State<_MapView> {
  final _mapController = MapController();
  final _search = TextEditingController();
  bool _mapReady = false;
  TenantMapResult? _fittedResult;

  @override
  void dispose() {
    _mapController.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Menyesuaikan kamera peta supaya semua pin hasil filter terlihat.
  void _fitResult(MapProvider provider) {
    final result = provider.result;
    if (!_mapReady || result == null || identical(result, _fittedResult)) {
      return;
    }
    _fittedResult = result;
    final points = [
      for (final tenant in result.tenants) tenant.point,
      if (provider.filters.center != null) provider.filters.center!,
    ];
    if (points.isEmpty) {
      _mapController.move(result.center, 12);
    } else if (points.length == 1) {
      _mapController.move(points.single, 15);
    } else {
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.all(48),
          maxZoom: 15,
        ),
      );
    }
  }

  Future<void> _showTenant(MapProvider provider, TenantLocation tenant) async {
    provider.select(tenant.id);
    if (_mapReady) {
      _mapController.move(
        tenant.point,
        math.max(_mapController.camera.zoom, 14),
      );
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => TenantDetail(
        tenant: tenant,
        distanceFrom: provider.filters.centerLabel,
      ),
    );
  }

  Future<void> _openFilters(MapProvider provider) async {
    final filters = await showModalBottomSheet<TenantFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _FilterSheet(filters: provider.filters, options: provider.options),
    );
    if (filters != null) await provider.applyFilters(filters);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MapProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fitResult(provider);
    });
    final role = widget.account?.role;
    final selected = provider.selectedTenant;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta Tenan'),
        actions: [
          if (role == AccountRole.customer)
            TextButton.icon(
              onPressed: () => context.push(AppRoutes.mapAddresses),
              icon: const Icon(Icons.home_work_outlined),
              label: const Text('Alamat saya'),
            ),
          if (role == AccountRole.tenant)
            TextButton.icon(
              onPressed: () => context.push(AppRoutes.mapTenantLocation),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Lokasi usaha'),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final mapHeight = math.min(320.0, constraints.maxHeight * 0.42);
          return Column(
            children: [
              _SearchBar(
                controller: _search,
                activeFilters: provider.filters.activeCount,
                onSubmitted: (query) => provider.applyFilters(
                  provider.filters.copyWith(query: query),
                ),
                onFilter: () => _openFilters(provider),
              ),
              _ActiveFilters(
                provider: provider,
                onClearQuery: () {
                  _search.clear();
                  provider.applyFilters(provider.filters.copyWith(query: ''));
                },
              ),
              SizedBox(
                height: mapHeight,
                child: OsmMap(
                  controller: _mapController,
                  initialCenter: defaultMapCenter,
                  initialZoom: 12,
                  onReady: () {
                    _mapReady = true;
                    _fitResult(provider);
                  },
                  onTap: (_) => provider.select(null),
                  layers: [
                    if (selected != null)
                      deliveryRadiusLayer(
                        context,
                        selected.point,
                        selected.deliveryRadiusKm,
                      ),
                    MarkerLayer(
                      markers: [
                        if (provider.filters.center case final center?)
                          pinMarker(
                            center,
                            MapPin(
                              icon: Icons.home,
                              tooltip: provider.filters.centerLabel,
                            ),
                          ),
                        for (final tenant in provider.tenants)
                          pinMarker(
                            tenant.point,
                            GestureDetector(
                              onTap: () => _showTenant(provider, tenant),
                              child: MapPin(
                                selected: tenant.id == selected?.id,
                                active: tenant.isOpenNow,
                                tooltip: tenant.name,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (provider.isLoading)
                const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: _TenantList(provider: provider, onTap: _showTenant),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.activeFilters,
    required this.onSubmitted,
    required this.onFilter,
  });

  final TextEditingController controller;
  final int activeFilters;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              decoration: const InputDecoration(
                hintText: 'Cari nama tenan atau area',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Badge.count(
            count: activeFilters,
            isLabelVisible: activeFilters > 0,
            child: IconButton.filledTonal(
              tooltip: 'Filter',
              onPressed: onFilter,
              icon: const Icon(Icons.tune),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip filter yang sedang aktif; ketuk silang untuk menghapusnya.
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.provider, required this.onClearQuery});

  final MapProvider provider;
  final VoidCallback onClearQuery;

  @override
  Widget build(BuildContext context) {
    final filters = provider.filters;
    final address = provider.defaultAddress;
    final chips = <Widget>[
      if (address != null)
        FilterChip(
          avatar: const Icon(Icons.home_outlined, size: 18),
          label: Text('Dekat ${address.label}'),
          selected: filters.center != null,
          onSelected: (_) => provider.toggleDefaultAddressCenter(),
        ),
      if (filters.query.trim().isNotEmpty)
        InputChip(
          label: Text('"${filters.query.trim()}"'),
          onDeleted: onClearQuery,
        ),
      if (filters.city case final city?)
        InputChip(
          label: Text(city),
          onDeleted: () =>
              provider.applyFilters(filters.copyWith(city: () => null)),
        ),
      if (filters.category case final category?)
        InputChip(
          label: Text(provider.options?.labelFor(category) ?? category),
          onDeleted: () =>
              provider.applyFilters(filters.copyWith(category: () => null)),
        ),
      if (filters.openNow)
        InputChip(
          label: const Text('Buka sekarang'),
          onDeleted: () =>
              provider.applyFilters(filters.copyWith(openNow: false)),
        ),
      if (filters.radiusKm case final radius?)
        InputChip(
          label: Text('≤ $radius km'),
          onDeleted: () =>
              provider.applyFilters(filters.copyWith(radiusKm: () => null)),
        ),
    ];
    if (chips.isEmpty) return const SizedBox(height: 4);
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) => chips[index],
      ),
    );
  }
}

class _TenantList extends StatelessWidget {
  const _TenantList({required this.provider, required this.onTap});

  final MapProvider provider;
  final void Function(MapProvider provider, TenantLocation tenant) onTap;

  @override
  Widget build(BuildContext context) {
    if (provider.errorMessage case final message?
        when provider.result == null) {
      return MapMessage(
        icon: Icons.cloud_off,
        message: message,
        actionLabel: 'Coba lagi',
        onAction: provider.load,
      );
    }
    if (provider.result == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final tenants = provider.tenants;
    return RefreshIndicator(
      onRefresh: provider.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            '${tenants.length} tenan ditemukan',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (provider.errorMessage case final message?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 8),
          if (tenants.isEmpty)
            const MapMessage(
              icon: Icons.search_off,
              message: 'Tidak ada tenan yang cocok dengan filter ini.',
            ),
          for (final tenant in tenants)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TenantCard(
                tenant: tenant,
                selected: tenant.id == provider.selectedTenantId,
                distanceFrom: provider.filters.centerLabel,
                onTap: () => onTap(provider, tenant),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.filters, required this.options});

  final TenantFilters filters;
  final TenantFilterOptions? options;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late TenantFilters _filters = widget.filters;

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filter tenan', style: theme.textTheme.titleLarge),
            if (options == null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Pilihan kota dan kategori gagal dimuat.'),
              ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _filters.city,
              decoration: const InputDecoration(
                labelText: 'Kota',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Semua kota')),
                for (final city in options?.cities ?? const <String>[])
                  DropdownMenuItem(value: city, child: Text(city)),
              ],
              onChanged: (value) => setState(
                () => _filters = _filters.copyWith(city: () => value),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _filters.category,
              decoration: const InputDecoration(
                labelText: 'Kategori makanan',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Semua kategori'),
                ),
                for (final category in options?.categories ?? const [])
                  DropdownMenuItem(
                    value: category.value,
                    child: Text(category.label),
                  ),
              ],
              onChanged: (value) => setState(
                () => _filters = _filters.copyWith(category: () => value),
              ),
            ),
            const SizedBox(height: 16),
            Text('Radius dari pusat peta', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua jarak'),
                  selected: _filters.radiusKm == null,
                  onSelected: (_) => setState(
                    () => _filters = _filters.copyWith(radiusKm: () => null),
                  ),
                ),
                for (final radius in options?.radiusKm ?? const [1, 3, 5, 10])
                  ChoiceChip(
                    label: Text('$radius km'),
                    selected: _filters.radiusKm == radius,
                    onSelected: (_) => setState(
                      () =>
                          _filters = _filters.copyWith(radiusKm: () => radius),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hanya yang buka sekarang'),
              value: _filters.openNow,
              onChanged: (value) =>
                  setState(() => _filters = _filters.copyWith(openNow: value)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      TenantFilters(
                        query: _filters.query,
                        center: _filters.center,
                        centerLabel: _filters.centerLabel,
                      ),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _filters),
                    child: const Text('Terapkan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
