import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../accounts/domain/entities/account.dart';
import '../../../accounts/presentation/providers/accounts_provider.dart';
import '../../domain/entities/tenant_location.dart';

/// Titik tengah default peta: Monas, sama dengan `DEFAULT_CENTER` di Django.
const defaultMapCenter = LatLng(-6.175392, 106.827153);

/// Peta OpenStreetMap dasar yang dipakai semua halaman modul Map.
class OsmMap extends StatelessWidget {
  const OsmMap({
    super.key,
    required this.initialCenter,
    this.initialZoom = 13,
    this.controller,
    this.onTap,
    this.onReady,
    this.layers = const [],
  });

  final LatLng initialCenter;
  final double initialZoom;
  final MapController? controller;
  final void Function(LatLng point)? onTap;
  final VoidCallback? onReady;
  final List<Widget> layers;

  /// Bisa dimatikan di widget test supaya tidak mengunduh tile dari internet.
  static bool showTiles = true;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: initialZoom,
        minZoom: 4,
        maxZoom: 19,
        onTap: onTap == null ? null : (_, point) => onTap!(point),
        onMapReady: onReady,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        if (showTiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'id.ac.ui.cs.pbp.sustainabowl_mobile',
          ),
        ...layers,
        SimpleAttributionLayer.singleLink(
          text: '© OpenStreetMap contributors',
          backgroundColor: Colors.white70,
        ),
      ],
    );
  }
}

/// Lingkaran radius pengiriman tenan, dalam meter di peta.
CircleLayer deliveryRadiusLayer(
  BuildContext context,
  LatLng point,
  double radiusKm,
) {
  final color = Theme.of(context).colorScheme.primary;
  return CircleLayer(
    circles: [
      CircleMarker(
        point: point,
        radius: radiusKm * 1000,
        useRadiusInMeter: true,
        color: color.withValues(alpha: 0.12),
        borderColor: color,
        borderStrokeWidth: 1.5,
      ),
    ],
  );
}

/// Pin peta. [selected] membuat pin lebih besar dan berwarna utama.
class MapPin extends StatelessWidget {
  const MapPin({
    super.key,
    this.selected = false,
    this.active = true,
    this.icon = Icons.location_on,
    this.tooltip,
  });

  final bool selected;
  final bool active;
  final IconData icon;
  final String? tooltip;

  static const size = 44.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final pin = Icon(
      icon,
      size: selected ? size : size * 0.8,
      color: !active
          ? colors.outline
          : selected
          ? colors.primary
          : colors.tertiary,
      shadows: const [Shadow(blurRadius: 4, color: Colors.black26)],
    );
    return tooltip == null ? pin : Tooltip(message: tooltip!, child: pin);
  }
}

Marker pinMarker(LatLng point, Widget child) => Marker(
  point: point,
  width: MapPin.size,
  height: MapPin.size,
  alignment: Alignment.topCenter,
  child: child,
);

/// Label status buka/tutup tenan.
class OpenStatusChip extends StatelessWidget {
  const OpenStatusChip({super.key, required this.tenant});

  final TenantLocation tenant;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final open = tenant.isOpenNow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: open ? colors.tertiaryContainer : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        open ? 'Buka' : 'Tutup',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: open ? colors.onTertiaryContainer : colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String formatKm(double km) =>
    km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';

/// Kartu tenan pada daftar di bawah peta.
class TenantCard extends StatelessWidget {
  const TenantCard({
    super.key,
    required this.tenant,
    required this.selected,
    required this.onTap,
    this.distanceFrom,
  });

  final TenantLocation tenant;
  final bool selected;
  final VoidCallback onTap;

  /// Nama titik pusat jarak, misalnya label alamat utama.
  final String? distanceFrom;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      elevation: 0,
      color: selected ? colors.primaryContainer : colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: colors.secondaryContainer,
                foregroundColor: colors.onSecondaryContainer,
                child: const Icon(Icons.storefront),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tenant.name,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        OpenStatusChip(tenant: tenant),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${tenant.categoryLabel} · ${tenant.area}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatKm(tenant.distanceKm)} '
                      '${distanceFrom == null ? 'dari pusat peta' : 'dari $distanceFrom'}'
                      ' · ${tenant.openingTime}–${tenant.closingTime}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Isi bottom sheet detail tenan.
class TenantDetail extends StatelessWidget {
  const TenantDetail({super.key, required this.tenant, this.distanceFrom});

  final TenantLocation tenant;
  final String? distanceFrom;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(tenant.name, style: theme.textTheme.titleLarge),
                ),
                OpenStatusChip(tenant: tenant),
              ],
            ),
            Text(tenant.categoryLabel, style: theme.textTheme.bodyMedium),
            row(
              Icons.place_outlined,
              [
                tenant.address,
                tenant.area,
              ].where((p) => p.isNotEmpty).join(', '),
            ),
            row(
              Icons.schedule,
              'Jam operasional ${tenant.openingTime}–${tenant.closingTime}',
            ),
            row(
              Icons.delivery_dining_outlined,
              'Radius pengiriman ${formatKm(tenant.deliveryRadiusKm)}',
            ),
            row(
              Icons.near_me_outlined,
              '${formatKm(tenant.distanceKm)} '
              '${distanceFrom == null ? 'dari pusat peta' : 'dari $distanceFrom'}',
            ),
            row(
              Icons.phone_outlined,
              tenant.phoneNumber ??
                  'Masuk di tab Accounts untuk melihat nomor telepon tenan.',
            ),
          ],
        ),
      ),
    );
  }
}

/// Pesan kosong atau gagal, dengan tombol coba lagi opsional.
class MapMessage extends StatelessWidget {
  const MapMessage({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Validator bersama: wajib diisi, tidak boleh hanya spasi, dan batas panjang
/// mengikuti `max_length` model Django.
String? Function(String?) requiredText(String label, int maxLength) => (value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return '$label wajib diisi.';
  if (text.length > maxLength) {
    return '$label maksimal $maxLength karakter.';
  }
  return null;
};

String? Function(String?) optionalText(String label, int maxLength) =>
    (value) => (value?.trim().length ?? 0) > maxLength
    ? '$label maksimal $maxLength karakter.'
    : null;

/// Halaman khusus peran tertentu: pelanggan untuk alamat, tenant untuk lokasi
/// usaha. Server tetap memeriksa izin; ini hanya supaya pesannya jelas.
class MapRoleGate extends StatelessWidget {
  const MapRoleGate({
    super.key,
    required this.title,
    required this.role,
    required this.message,
    required this.child,
  });

  final String title;
  final AccountRole role;
  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (restoring, account) = context
        .select<AccountsProvider?, (bool, Account?)>(
          (accounts) => (accounts?.restoring ?? false, accounts?.account),
        );
    if (restoring) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (account?.role != role) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: MapMessage(
          icon: Icons.lock_outline,
          message: message,
          actionLabel: account == null ? 'Masuk di Accounts' : null,
          onAction: account == null
              ? () => context.go(AppRoutes.accounts)
              : null,
        ),
      );
    }
    return child;
  }
}

Future<bool> confirmMapAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

void showMapMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
