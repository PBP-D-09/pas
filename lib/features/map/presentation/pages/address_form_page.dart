import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../accounts/domain/entities/account.dart';
import '../../domain/entities/delivery_address.dart';
import '../../domain/entities/map_place.dart';
import '../../domain/repositories/map_repository.dart';
import '../../domain/usecases/manage_addresses.dart';
import '../providers/location_picker_provider.dart';
import '../widgets/location_picker.dart';
import '../widgets/map_widgets.dart';

/// Formulir tambah (Create) dan ubah (Update) alamat pengiriman.
class AddressFormPage extends StatelessWidget {
  const AddressFormPage({super.key, required this.repository, this.addressId});

  final MapRepository repository;

  /// `null` untuk alamat baru.
  final int? addressId;

  String get _title => addressId == null ? 'Tambah Alamat' : 'Ubah Alamat';

  @override
  Widget build(BuildContext context) {
    return MapRoleGate(
      title: _title,
      role: AccountRole.customer,
      message: 'Masuk sebagai pelanggan untuk mengelola alamat pengiriman.',
      child: addressId == null
          ? _AddressForm(repository: repository, title: _title)
          : _EditAddressLoader(
              repository: repository,
              addressId: addressId!,
              title: _title,
            ),
    );
  }
}

/// Mengambil alamat dari server sekali saja, lalu menampilkan formulirnya.
class _EditAddressLoader extends StatefulWidget {
  const _EditAddressLoader({
    required this.repository,
    required this.addressId,
    required this.title,
  });

  final MapRepository repository;
  final int addressId;
  final String title;

  @override
  State<_EditAddressLoader> createState() => _EditAddressLoaderState();
}

class _EditAddressLoaderState extends State<_EditAddressLoader> {
  late final Future<DeliveryAddress> _address = GetAddress(widget.repository)(
    widget.addressId,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DeliveryAddress>(
      future: _address,
      builder: (context, snapshot) {
        final address = snapshot.data;
        if (address != null) {
          return _AddressForm(
            repository: widget.repository,
            title: widget.title,
            address: address,
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(widget.title)),
          body: snapshot.hasError
              ? MapMessage(
                  icon: Icons.error_outline,
                  message: snapshot.error.toString(),
                )
              : const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

class _AddressForm extends StatefulWidget {
  const _AddressForm({
    required this.repository,
    required this.title,
    this.address,
  });

  final MapRepository repository;
  final String title;
  final DeliveryAddress? address;

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.address?.label);
  late final _recipient = TextEditingController(
    text: widget.address?.recipientName,
  );
  late final _phone = TextEditingController(text: widget.address?.phoneNumber);
  late final _address = TextEditingController(text: widget.address?.address);
  late final _landmark = TextEditingController(text: widget.address?.landmark);
  late final _note = TextEditingController(text: widget.address?.courierNote);
  late bool _isDefault = widget.address?.isDefault ?? false;
  late final _picker = LocationPickerProvider(
    widget.repository,
    initialPoint: widget.address?.point,
  );

  Map<String, String> _serverErrors = const {};
  String? _pointError;
  bool _saving = false;

  static final _phonePattern = RegExp(r'^\+?[0-9][0-9\s-]{7,28}$');

  @override
  void dispose() {
    for (final controller in [
      _label,
      _recipient,
      _phone,
      _address,
      _landmark,
      _note,
    ]) {
      controller.dispose();
    }
    _picker.dispose();
    super.dispose();
  }

  void _fillAddress(MapPlace place) {
    _address.text = place.displayName;
    setState(() => _pointError = null);
  }

  Future<void> _save() async {
    setState(() {
      _serverErrors = const {};
      _pointError = _picker.point == null
          ? 'Pilih titik lokasi di peta atau lewat pencarian.'
          : null;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || _pointError != null) return;

    final draft = DeliveryAddressDraft(
      label: _label.text.trim(),
      recipientName: _recipient.text.trim(),
      phoneNumber: _phone.text.trim(),
      address: _address.text.trim(),
      landmark: _landmark.text.trim(),
      courierNote: _note.text.trim(),
      point: _picker.point!,
      isDefault: _isDefault,
    );
    setState(() => _saving = true);
    try {
      await SaveAddress(widget.repository)(draft, id: widget.address?.id);
      if (!mounted) return;
      showMapMessage(
        context,
        widget.address == null
            ? 'Alamat baru tersimpan.'
            : 'Alamat diperbarui.',
      );
      context.pop(true);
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

  InputDecoration _decoration(
    String label,
    String field, {
    String? hint,
    IconData? icon,
  }) => InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon),
    border: const OutlineInputBorder(),
    errorText: _serverErrors[field],
    errorMaxLines: 3,
  );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ChangeNotifierProvider.value(
                value: _picker,
                child: LocationPicker(
                  onPlaceResolved: _fillAddress,
                  errorText: _pointError,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _label,
                decoration: _decoration(
                  'Label alamat',
                  'label',
                  hint: 'Rumah, Kantor, Kos',
                  icon: Icons.bookmark_outline,
                ),
                textInputAction: TextInputAction.next,
                validator: requiredText('Label alamat', 50),
              ),
              gap,
              TextFormField(
                controller: _recipient,
                decoration: _decoration(
                  'Nama penerima',
                  'recipient_name',
                  icon: Icons.person_outline,
                ),
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                validator: requiredText('Nama penerima', 100),
              ),
              gap,
              TextFormField(
                controller: _phone,
                decoration: _decoration(
                  'Nomor telepon penerima',
                  'phone_number',
                  hint: '081234567890',
                  icon: Icons.phone_outlined,
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  final error = requiredText('Nomor telepon', 30)(value);
                  if (error != null) return error;
                  return _phonePattern.hasMatch(value!.trim())
                      ? null
                      : 'Masukkan nomor telepon yang valid (minimal 8 angka).';
                },
              ),
              gap,
              TextFormField(
                controller: _address,
                decoration: _decoration(
                  'Alamat lengkap',
                  'address',
                  hint: 'Terisi otomatis saat memilih titik di peta',
                  icon: Icons.home_outlined,
                ),
                minLines: 2,
                maxLines: 4,
                validator: requiredText('Alamat lengkap', 255),
              ),
              gap,
              TextFormField(
                controller: _landmark,
                decoration: _decoration(
                  'Patokan lokasi (opsional)',
                  'landmark',
                  hint: 'Dekat masjid, pagar hijau',
                  icon: Icons.flag_outlined,
                ),
                textInputAction: TextInputAction.next,
                validator: optionalText('Patokan lokasi', 150),
              ),
              gap,
              TextFormField(
                controller: _note,
                decoration: _decoration(
                  'Catatan untuk kurir (opsional)',
                  'courier_note',
                  hint: 'Titip di satpam, telepon dulu',
                  icon: Icons.sticky_note_2_outlined,
                ),
                validator: optionalText('Catatan untuk kurir', 255),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Jadikan alamat utama'),
                subtitle: const Text('Alamat utama dipakai saat checkout.'),
                value: _isDefault,
                onChanged: (value) => setState(() => _isDefault = value),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Simpan alamat'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
