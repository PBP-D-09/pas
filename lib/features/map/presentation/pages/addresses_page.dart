import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../accounts/domain/entities/account.dart';
import '../../domain/entities/delivery_address.dart';
import '../../domain/repositories/map_repository.dart';
import '../providers/addresses_provider.dart';
import '../widgets/map_widgets.dart';

/// Daftar alamat pengiriman pelanggan (Read, Delete, dan pilih alamat utama).
class AddressesPage extends StatelessWidget {
  const AddressesPage({super.key, required this.repository});

  final MapRepository repository;

  @override
  Widget build(BuildContext context) {
    return MapRoleGate(
      title: 'Alamat Pengiriman',
      role: AccountRole.customer,
      message: 'Masuk sebagai pelanggan untuk mengelola alamat pengiriman.',
      child: ChangeNotifierProvider(
        create: (_) => AddressesProvider(repository)..load(),
        child: const _AddressesView(),
      ),
    );
  }
}

class _AddressesView extends StatelessWidget {
  const _AddressesView();

  Future<void> _openForm(BuildContext context, String location) async {
    final provider = context.read<AddressesProvider>();
    final saved = await context.push<bool>(location);
    if (saved == true) await provider.load();
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String success,
  ) async {
    try {
      await action();
      if (context.mounted) showMapMessage(context, success);
    } on AppFailure catch (error) {
      if (context.mounted) showMapMessage(context, error.message);
    }
  }

  Future<void> _delete(BuildContext context, DeliveryAddress address) async {
    final provider = context.read<AddressesProvider>();
    final confirmed = await confirmMapAction(
      context,
      title: 'Hapus alamat?',
      message: 'Alamat "${address.label}" akan dihapus dari daftar tersimpan.',
      confirmLabel: 'Hapus',
    );
    if (!confirmed || !context.mounted) return;
    await _run(
      context,
      () => provider.delete(address.id),
      'Alamat "${address.label}" dihapus.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AddressesProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Alamat Pengiriman')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context, AppRoutes.mapNewAddress),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Tambah alamat'),
      ),
      body: switch (provider) {
        AddressesProvider(loaded: false, isLoading: true) => const Center(
          child: CircularProgressIndicator(),
        ),
        AddressesProvider(loaded: false, errorMessage: final message?) =>
          MapMessage(
            icon: Icons.cloud_off,
            message: message,
            actionLabel: 'Coba lagi',
            onAction: provider.load,
          ),
        _ when provider.addresses.isEmpty => MapMessage(
          icon: Icons.location_off_outlined,
          message:
              'Belum ada alamat tersimpan. Tambahkan alamat untuk dipakai '
              'saat checkout.',
          actionLabel: 'Tambah alamat',
          onAction: () => _openForm(context, AppRoutes.mapNewAddress),
        ),
        _ => RefreshIndicator(
          onRefresh: provider.load,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: provider.addresses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final address = provider.addresses[index];
              return _AddressCard(
                address: address,
                busy: provider.busyId == address.id,
                onEdit: () =>
                    _openForm(context, AppRoutes.mapEditAddress(address.id)),
                onDelete: () => _delete(context, address),
                onSetDefault: () => _run(
                  context,
                  () => provider.setDefault(address.id),
                  '"${address.label}" jadi alamat utama.',
                ),
              );
            },
          ),
        ),
      },
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  final DeliveryAddress address;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget detail(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colors.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );

    return Card(
      elevation: 0,
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: address.isDefault ? colors.primary : colors.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    address.label,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (address.isDefault)
                  Chip(
                    label: const Text('Utama'),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: colors.primaryContainer,
                    side: BorderSide.none,
                  ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            ),
            detail(
              Icons.person_outline,
              '${address.recipientName} · ${address.phoneNumber}',
            ),
            detail(Icons.place_outlined, address.address),
            if (address.landmark.isNotEmpty)
              detail(Icons.flag_outlined, 'Patokan: ${address.landmark}'),
            if (address.courierNote.isNotEmpty)
              detail(Icons.sticky_note_2_outlined, address.courierNote),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (!address.isDefault)
                  TextButton.icon(
                    onPressed: busy ? null : onSetDefault,
                    icon: const Icon(Icons.star_outline),
                    label: const Text('Jadikan utama'),
                  ),
                TextButton.icon(
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : onDelete,
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
