import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../accounts/domain/entities/account.dart';
import '../../domain/entities/map_place.dart';
import '../../domain/entities/tenant_location.dart';
import '../../domain/repositories/map_repository.dart';
import '../../domain/usecases/get_tenant_locations.dart';
import '../../domain/usecases/manage_tenant_location.dart';
import '../providers/location_picker_provider.dart';
import '../widgets/location_picker.dart';
import '../widgets/map_widgets.dart';

/// Tenant mengatur titik lokasi usaha, jam operasional, dan radius pengiriman.
class TenantLocationPage extends StatelessWidget {
  const TenantLocationPage({super.key, required this.repository});

  final MapRepository repository;

  @override
  Widget build(BuildContext context) {
    return MapRoleGate(
      title: 'Lokasi Usaha',
      role: AccountRole.tenant,
      message: 'Masuk sebagai tenant untuk mengatur lokasi usaha.',
      child: _TenantLocationLoader(repository: repository),
    );
  }
}

class _LoadedLocation {
  const _LoadedLocation(this.location, this.options);

  final TenantLocation? location;
  final TenantFilterOptions options;
}

class _TenantLocationLoader extends StatefulWidget {
  const _TenantLocationLoader({required this.repository});

  final MapRepository repository;

  @override
  State<_TenantLocationLoader> createState() => _TenantLocationLoaderState();
}

class _TenantLocationLoaderState extends State<_TenantLocationLoader> {
  late Future<_LoadedLocation> _future = _load();

  Future<_LoadedLocation> _load() async {
    final location = await GetOwnTenantLocation(widget.repository)();
    final options = await GetTenantFilterOptions(widget.repository)();
    return _LoadedLocation(location, options);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_LoadedLocation>(
      future: _future,
      builder: (context, snapshot) {
        final loaded = snapshot.data;
        if (loaded != null &&
            snapshot.connectionState == ConnectionState.done) {
          return _TenantLocationForm(
            // Bangun ulang formulir setelah lokasi dihapus.
            key: ValueKey(loaded),
            repository: widget.repository,
            location: loaded.location,
            options: loaded.options,
            onDeleted: () => setState(() => _future = _load()),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Lokasi Usaha')),
          body: snapshot.hasError
              ? MapMessage(
                  icon: Icons.cloud_off,
                  message: snapshot.error.toString(),
                  actionLabel: 'Coba lagi',
                  onAction: () => setState(() => _future = _load()),
                )
              : const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

class _TenantLocationForm extends StatefulWidget {
  const _TenantLocationForm({
    super.key,
    required this.repository,
    required this.location,
    required this.options,
    required this.onDeleted,
  });

  final MapRepository repository;
  final TenantLocation? location;
  final TenantFilterOptions options;
  final VoidCallback onDeleted;

  @override
  State<_TenantLocationForm> createState() => _TenantLocationFormState();
}

class _TenantLocationFormState extends State<_TenantLocationForm> {
  final _formKey = GlobalKey<FormState>();
  late TenantLocation? _location = widget.location;
  late final _address = TextEditingController(text: _location?.address);
  late final _district = TextEditingController(text: _location?.district);
  late final _city = TextEditingController(text: _location?.city);
  late final _radius = TextEditingController(
    text: (_location?.deliveryRadiusKm ?? 3).toStringAsFixed(1),
  );
  late String _category =
      _location?.category ?? widget.options.categories.first.value;
  late TimeOfDay _opening = _parseTime(_location?.openingTime ?? '08:00');
  late TimeOfDay _closing = _parseTime(_location?.closingTime ?? '21:00');
  late final _picker = LocationPickerProvider(
    widget.repository,
    initialPoint: _location?.point,
  );

  Map<String, String> _serverErrors = const {};
  String? _pointError;
  bool _saving = false;

  static TimeOfDay _parseTime(String value) {
    final [hour, minute, ...] = value.split(':').map(int.parse).toList();
    return TimeOfDay(hour: hour, minute: minute);
  }

  static String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  double? get _radiusKm => double.tryParse(_radius.text.replaceAll(',', '.'));

  @override
  void initState() {
    super.initState();
    _radius.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final controller in [_address, _district, _city, _radius]) {
      controller.dispose();
    }
    _picker.dispose();
    super.dispose();
  }

  void _fillFromPlace(MapPlace place) {
    _address.text = place.name.isEmpty ? place.displayName : place.name;
    setState(() => _pointError = null);
  }

  Future<void> _pickTime({required bool opening}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: opening ? _opening : _closing,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => opening ? _opening = picked : _closing = picked);
  }

  Future<void> _save() async {
    setState(() {
      _serverErrors = const {};
      _pointError = _picker.point == null
          ? 'Pilih titik lokasi usaha di peta atau lewat pencarian.'
          : null;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || _pointError != null) return;

    setState(() => _saving = true);
    try {
      final saved = await SaveOwnTenantLocation(widget.repository)(
        TenantLocationDraft(
          address: _address.text.trim(),
          district: _district.text.trim(),
          city: _city.text.trim(),
          category: _category,
          openingTime: _formatTime(_opening),
          closingTime: _formatTime(_closing),
          deliveryRadiusKm: _radiusKm!,
          point: _picker.point!,
        ),
      );
      if (!mounted) return;
      setState(() => _location = saved);
      showMapMessage(context, 'Lokasi usaha tersimpan dan tampil di peta.');
    } on AppFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _serverErrors = error.fieldErrors;
        final pointError =
            error.fieldErrors['latitude'] ?? error.fieldErrors['longitude'];
        if (pointError != null) _pointError = pointError;
      });
      showMapMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await confirmMapAction(
      context,
      title: 'Hapus lokasi usaha?',
      message:
          'Tenan Anda tidak akan tampil lagi di peta sampai lokasinya '
          'diatur ulang.',
      confirmLabel: 'Hapus',
    );
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      await DeleteOwnTenantLocation(widget.repository)();
      if (!mounted) return;
      showMapMessage(context, 'Lokasi usaha dihapus dari peta.');
      widget.onDeleted();
    } on AppFailure catch (error) {
      if (mounted) showMapMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _decoration(String label, String field, {String? hint}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        errorText: _serverErrors[field],
        errorMaxLines: 3,
      );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    final theme = Theme.of(context);
    final location = _location;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lokasi Usaha'),
        actions: [
          if (location != null)
            IconButton(
              tooltip: 'Hapus lokasi',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                elevation: 0,
                color: location == null
                    ? theme.colorScheme.errorContainer.withValues(alpha: 0.4)
                    : theme.colorScheme.tertiaryContainer,
                child: ListTile(
                  leading: Icon(
                    location == null ? Icons.location_off : Icons.storefront,
                  ),
                  title: Text(
                    location == null
                        ? 'Lokasi usaha belum diatur'
                        : '${location.name} tampil di peta',
                  ),
                  subtitle: Text(
                    location == null
                        ? 'Pelanggan belum bisa menemukan tenan Anda di peta.'
                        : '${location.isOpenNow ? 'Sedang buka' : 'Sedang tutup'}'
                              ' · radius ${formatKm(location.deliveryRadiusKm)}',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ChangeNotifierProvider.value(
                value: _picker,
                child: LocationPicker(
                  onPlaceResolved: _fillFromPlace,
                  errorText: _pointError,
                  radiusKm: _radiusKm != null && _radiusKm! > 0
                      ? _radiusKm
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                decoration: _decoration('Alamat', 'address'),
                validator: requiredText('Alamat', 255),
              ),
              gap,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _district,
                      decoration: _decoration(
                        'Kecamatan/area',
                        'district',
                        hint: 'Opsional',
                      ),
                      validator: optionalText('Kecamatan/area', 100),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _city,
                      decoration: _decoration('Kota', 'city'),
                      validator: requiredText('Kota', 100),
                    ),
                  ),
                ],
              ),
              gap,
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: _decoration('Kategori makanan', 'category'),
                items: [
                  for (final category in widget.options.categories)
                    DropdownMenuItem(
                      value: category.value,
                      child: Text(category.label),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _category = value ?? _category),
              ),
              gap,
              Row(
                children: [
                  Expanded(
                    child: _TimeField(
                      label: 'Jam buka',
                      value: _formatTime(_opening),
                      error: _serverErrors['opening_time'],
                      onTap: () => _pickTime(opening: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TimeField(
                      label: 'Jam tutup',
                      value: _formatTime(_closing),
                      error: _serverErrors['closing_time'],
                      onTap: () => _pickTime(opening: false),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 12),
                child: Text(
                  'Jam tutup boleh lebih kecil dari jam buka untuk usaha yang '
                  'buka melewati tengah malam.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              gap,
              TextFormField(
                controller: _radius,
                decoration: _decoration(
                  'Radius pengiriman (km)',
                  'delivery_radius_km',
                  hint: '0,5 sampai 50',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final radius = _radiusKm;
                  if (value == null || value.trim().isEmpty) {
                    return 'Radius pengiriman wajib diisi.';
                  }
                  if (radius == null) return 'Masukkan angka, misalnya 3,5.';
                  if (radius < 0.5 || radius > 50) {
                    return 'Radius harus antara 0,5 dan 50 km.';
                  }
                  final decimals = value.trim().split(RegExp('[.,]'));
                  if (decimals.length > 1 && decimals.last.length > 1) {
                    return 'Gunakan paling banyak 1 angka di belakang koma.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  location == null ? 'Simpan lokasi usaha' : 'Perbarui lokasi',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onTap,
    this.error,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.schedule),
          errorText: error,
        ),
        child: Text(value),
      ),
    );
  }
}
