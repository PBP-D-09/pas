import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/account.dart';
import '../providers/accounts_provider.dart';
import '../widgets/accounts_widgets.dart';
import 'accounts_form_page.dart';

class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AccountsProvider>();
    if (accounts.restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (accounts.sessionError case final String error) {
      return Scaffold(
        appBar: AppBar(title: const Text('Accounts')),
        body: AccountsMessage(message: error, onRetry: accounts.restore),
      );
    }
    if (!accounts.signedIn) {
      return const AccountsFormPage(mode: AccountsFormMode.login);
    }
    return _AccountsDashboard(key: ValueKey(accounts.account!.id));
  }
}

class _AccountsDashboard extends StatefulWidget {
  const _AccountsDashboard({super.key});

  @override
  State<_AccountsDashboard> createState() => _AccountsDashboardState();
}

class _AccountsDashboardState extends State<_AccountsDashboard> {
  bool _pickingPhoto = false;

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _perform(Future<void> Function() action) async {
    try {
      await action();
    } on AppFailure catch (error) {
      _message(error.message);
    }
  }

  Future<void> _logout(AccountsProvider accounts) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final revoked = await accounts.logout();
      if (!revoked && messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Anda telah keluar dari perangkat. Pencabutan sesi di server belum terkonfirmasi.',
            ),
          ),
        );
      }
    } on AppFailure catch (error) {
      _message(error.message);
    }
  }

  Future<void> _photo(AccountsProvider accounts) async {
    setState(() => _pickingPhoto = true);
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (image == null || !mounted) return;
      final contentType = switch (image.name.split('.').last.toLowerCase()) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => throw const AppFailure('Pilih foto JPEG, PNG, atau WebP.'),
      };
      if (await image.length() > 5 * 1024 * 1024) {
        throw const AppFailure('Ukuran foto maksimal 5 MB.');
      }
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      await accounts.uploadPhoto(
        AccountPhoto(name: image.name, contentType: contentType, bytes: bytes),
      );
    } on AppFailure catch (error) {
      _message(error.message);
    } on PlatformException {
      _message('Galeri foto tidak dapat dibuka.');
    } on Exception {
      _message('Foto tidak dapat dibaca.');
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _addAllergy(AccountsProvider accounts) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _AllergyDialog(),
    );
    if (!mounted || name == null) return;
    await _perform(() => accounts.addAllergy(name));
  }

  Future<void> _reset(AccountsProvider accounts) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Eco Points?'),
        content: const Text(
          'Eco Points dan CO₂ yang ditampilkan akan dimulai kembali dari nol.',
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => context.pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _perform(accounts.resetEcoPoints);
  }

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AccountsProvider>();
    final disabled = accounts.busy || _pickingPhoto;
    final customer = accounts.customer;
    final tenant = accounts.tenant;
    final photo = customer?.photo ?? tenant?.photo;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: disabled ? null : () => _logout(accounts),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            disabled ? Future<void>.value() : _perform(accounts.refresh),
        child: AccountContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (disabled) const LinearProgressIndicator(),
              if (accounts.dashboardError case final String error)
                AccountsMessage(
                  message: error,
                  onRetry: disabled ? null : () => _perform(accounts.refresh),
                ),
              if (customer != null || tenant != null) ...[
                AccountSection(
                  title: tenant?.name ?? customer!.fullName,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ClipOval(
                        child: SizedBox.square(
                          dimension: 72,
                          child: photo == null
                              ? const Icon(
                                  Icons.account_circle_outlined,
                                  size: 64,
                                )
                              : Image.network(
                                  photo.toString(),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.account_circle_outlined,
                                    size: 64,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    if (tenant != null) Text(tenant.fullName),
                    Text(customer?.email ?? tenant!.email),
                    if ((customer?.phoneNumber ?? tenant?.phoneNumber ?? '')
                        .isNotEmpty)
                      Text(customer?.phoneNumber ?? tenant!.phoneNumber),
                    if (customer?.birthDate case final DateTime birthDate)
                      Text(
                        MaterialLocalizations.of(context)
                            .formatMediumDate(birthDate),
                      ),
                    if (tenant != null && tenant.cuisines.isNotEmpty)
                      Text(tenant.cuisines.join(', ')),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: disabled
                              ? null
                              : () => context.go('/accounts/edit'),
                          child: const Text('Edit profil'),
                        ),
                        TextButton(
                          onPressed: disabled ? null : () => _photo(accounts),
                          child: const Text('Ganti foto'),
                        ),
                      ],
                    ),
                  ],
                ),
                if (customer != null) ...[
                  AccountSection(
                    title: 'Eco Points',
                    children: [
                      Text('${customer.eco.points} poin'),
                      Text(
                        '${customer.eco.co2Saved.toStringAsFixed(2)} kg CO₂ dihemat',
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: disabled
                                ? null
                                : () => context.go('/accounts/history'),
                            child: const Text('Lihat riwayat'),
                          ),
                          TextButton(
                            onPressed: disabled ? null : () => _reset(accounts),
                            child: const Text('Reset Eco Points'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  AccountSection(
                    title: 'Preferensi diet',
                    children: [
                      if (accounts.diets.isEmpty &&
                          !disabled &&
                          accounts.dashboardError == null)
                        const Text('Belum ada pilihan diet.'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final diet in accounts.diets)
                            FilterChip(
                              label: Text(diet.label),
                              selected: diet.selected,
                              onSelected: disabled
                                  ? null
                                  : (_) => _perform(
                                      () => accounts.toggleDiet(diet.code),
                                    ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  AccountSection(
                    title: 'Alergi',
                    children: [
                      if (customer.allergies.isEmpty)
                        const Text('Belum ada alergi.'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final allergy in customer.allergies)
                            InputChip(
                              label: Text(allergy.name),
                              onDeleted: disabled
                                  ? null
                                  : () => _perform(
                                      () => accounts.deleteAllergy(allergy.id),
                                    ),
                              deleteButtonTooltipMessage:
                                  'Hapus ${allergy.name}',
                            ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: disabled
                              ? null
                              : () => _addAllergy(accounts),
                          child: const Text('Tambah alergi'),
                        ),
                      ),
                    ],
                  ),
                  if (accounts.recommendations
                      case final Recommendations recommendations)
                    _RecommendationSection(data: recommendations),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AllergyDialog extends StatefulWidget {
  const _AllergyDialog();

  @override
  State<_AllergyDialog> createState() => _AllergyDialogState();
}

class _AllergyDialogState extends State<_AllergyDialog> {
  String _name = '';

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Tambah alergi'),
    content: TextField(
      autofocus: true,
      maxLength: 50,
      decoration: const InputDecoration(labelText: 'Nama alergi'),
      onChanged: (value) => setState(() => _name = value.trim()),
    ),
    actions: [
      TextButton(onPressed: () => context.pop(), child: const Text('Batal')),
      FilledButton(
        onPressed: _name.isEmpty ? null : () => context.pop(_name),
        child: const Text('Tambah'),
      ),
    ],
  );
}

class _RecommendationSection extends StatelessWidget {
  const _RecommendationSection({required this.data});

  final Recommendations data;

  @override
  Widget build(BuildContext context) => AccountSection(
    title: 'Rekomendasi menu',
    children: [
      if (data.unsupportedDiets.isNotEmpty)
        Text(
          'Preferensi yang belum didukung katalog: ${data.unsupportedDiets.join(', ')}.',
        )
      else if (data.items.isEmpty)
        const Text(
          'Belum ada menu yang sesuai dengan preferensi dan alergimu.',
        ),
      for (final item in data.items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.photo case final Uri photo)
                Image.network(
                  photo.toString(),
                  height: 120,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              Text(item.name, style: Theme.of(context).textTheme.titleSmall),
              Text('${item.tenantName} · Rp${item.price}'),
              if (item.vegetarian) const Text('Vegetarian'),
              if (item.description.isNotEmpty) Text(item.description),
              if (item.allergenInfo.isNotEmpty)
                Text('Alergen: ${item.allergenInfo}'),
            ],
          ),
        ),
    ],
  );
}
