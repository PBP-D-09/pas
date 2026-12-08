import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/app_failure.dart';
import '../providers/accounts_provider.dart';
import '../widgets/accounts_widgets.dart';

enum AccountsFormMode { login, customerRegistration, tenantRegistration, edit }

class AccountsFormPage extends StatefulWidget {
  const AccountsFormPage({super.key, required this.mode});

  final AccountsFormMode mode;

  @override
  State<AccountsFormPage> createState() => _AccountsFormPageState();
}

class _AccountsFormPageState extends State<AccountsFormPage> {
  final _form = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _tenantName = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _birthDate;
  AppFailure? _failure;
  bool _populated = false;

  bool get _login => widget.mode == AccountsFormMode.login;
  bool get _editing => widget.mode == AccountsFormMode.edit;

  @override
  void dispose() {
    for (final controller in [
      _fullName,
      _email,
      _password,
      _confirmation,
      _tenantName,
      _phone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _populate(AccountsProvider accounts) {
    if (_populated) return;
    _populated = true;
    final customer = accounts.customer;
    final tenant = accounts.tenant;
    _fullName.text = customer?.fullName ?? tenant?.fullName ?? '';
    _email.text = customer?.email ?? tenant?.email ?? '';
    _phone.text = customer?.phoneNumber ?? tenant?.phoneNumber ?? '';
    _tenantName.text = tenant?.name ?? '';
    _birthDate = customer?.birthDate;
  }

  Future<void> _submit(AccountsProvider accounts) async {
    setState(() => _failure = null);
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final fullName = _fullName.text.trim();
    final email = _email.text.trim();
    final phone = _phone.text.trim();
    final tenant = _tenantName.text.trim();
    try {
      switch (widget.mode) {
        case AccountsFormMode.login:
          await accounts.login(email, _password.text);
        case AccountsFormMode.customerRegistration:
          await accounts.registerCustomer(
            fullName: fullName,
            email: email,
            password: _password.text,
            passwordConfirmation: _confirmation.text,
          );
        case AccountsFormMode.tenantRegistration:
          await accounts.registerTenant(
            fullName: fullName,
            email: email,
            password: _password.text,
            passwordConfirmation: _confirmation.text,
            tenantName: tenant,
            phoneNumber: phone,
          );
        case AccountsFormMode.edit:
          if (accounts.isCustomer) {
            await accounts.updateCustomer(
              fullName: fullName,
              email: email,
              birthDate: _birthDate,
              phoneNumber: phone,
            );
          } else {
            await accounts.updateTenant(
              fullName: fullName,
              email: email,
              name: tenant,
              phoneNumber: phone,
            );
          }
          if (mounted) context.go('/accounts');
      }
    } on AppFailure catch (error) {
      if (mounted) setState(() => _failure = error);
    }
  }

  Future<void> _pickBirthDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final storedDate = _birthDate;
    final first = DateTime(1900);
    final initial =
        storedDate != null &&
            !storedDate.isBefore(first) &&
            !storedDate.isAfter(today)
        ? storedDate
        : today;
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: today,
      initialDate: initial,
    );
    if (mounted && date != null) setState(() => _birthDate = date);
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String field, {
    required bool enabled,
    bool requiredField = true,
    int? maxLength,
    TextInputType? keyboardType,
    bool obscureText = false,
    String? Function(String)? validate,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      enabled: enabled,
      maxLength: maxLength,
      keyboardType: keyboardType,
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,
        errorText: _failure?.fieldErrors[field],
        border: const OutlineInputBorder(),
        counterText: maxLength == null ? null : '',
      ),
      validator: (value) {
        final text = value ?? '';
        if (requiredField &&
            (obscureText ? text.isEmpty : text.trim().isEmpty)) {
          return 'Wajib diisi.';
        }
        return validate?.call(text);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AccountsProvider>();
    final title = switch (widget.mode) {
      AccountsFormMode.login => 'Accounts',
      AccountsFormMode.customerRegistration => 'Daftar sebagai pelanggan',
      AccountsFormMode.tenantRegistration => 'Daftar sebagai tenant',
      AccountsFormMode.edit => 'Edit profil',
    };
    if (_editing && accounts.customer == null && accounts.tenant == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: AccountsMessage(
          message: accounts.dashboardError ?? 'Profil belum tersedia.',
          onRetry: accounts.busy ? null : accounts.refresh,
        ),
      );
    }
    if (_editing) _populate(accounts);
    final tenant =
        widget.mode == AccountsFormMode.tenantRegistration ||
        (_editing && !accounts.isCustomer);
    final enabled = !accounts.busy;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AccountContent(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_login) ...[
                Text(
                  'Masuk ke SustainaBowl',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
              ],
              if (!_login)
                _field(
                  _fullName,
                  tenant ? 'Nama penanggung jawab' : 'Nama lengkap',
                  'full_name',
                  enabled: enabled,
                  maxLength: 150,
                ),
              if (tenant)
                _field(
                  _tenantName,
                  'Nama usaha',
                  _editing ? 'name' : 'tenant_name',
                  enabled: enabled,
                  maxLength: 150,
                ),
              _field(
                _email,
                'Email',
                'email',
                enabled: enabled,
                keyboardType: TextInputType.emailAddress,
                validate: (value) =>
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
                    ? null
                    : 'Masukkan alamat email yang valid.',
              ),
              if (tenant || _editing)
                _field(
                  _phone,
                  'Nomor telepon',
                  'phone_number',
                  enabled: enabled,
                  requiredField: tenant,
                  maxLength: 30,
                  keyboardType: TextInputType.phone,
                ),
              if (_editing && !tenant) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: enabled ? _pickBirthDate : null,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          _birthDate == null
                              ? 'Pilih tanggal lahir'
                              : MaterialLocalizations.of(context)
                                    .formatMediumDate(_birthDate!),
                        ),
                      ),
                    ),
                    if (_birthDate != null)
                      IconButton(
                        tooltip: 'Kosongkan tanggal lahir',
                        onPressed: enabled
                            ? () => setState(() => _birthDate = null)
                            : null,
                        icon: const Icon(Icons.clear),
                      ),
                  ],
                ),
                if (_failure?.fieldErrors['birth_date'] case final String error)
                  Text(error),
              ],
              if (!_editing)
                _field(
                  _password,
                  'Kata sandi',
                  'password',
                  enabled: enabled,
                  obscureText: true,
                ),
              if (!_editing && !_login)
                _field(
                  _confirmation,
                  'Ulangi kata sandi',
                  'password2',
                  enabled: enabled,
                  obscureText: true,
                  validate: (value) => value == _password.text
                      ? null
                      : 'Kata sandi tidak cocok.',
                ),
              if (_failure case final AppFailure error)
                Text(
                  error.message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 16),
              if (!enabled) const LinearProgressIndicator(),
              FilledButton(
                onPressed: enabled ? () => _submit(accounts) : null,
                child: Text(
                  _editing
                      ? 'Simpan perubahan'
                      : _login
                      ? 'Masuk'
                      : 'Daftar',
                ),
              ),
              if (_login) ...[
                TextButton(
                  onPressed: enabled
                      ? () => context.go('/accounts/register')
                      : null,
                  child: const Text('Daftar sebagai pelanggan'),
                ),
                TextButton(
                  onPressed: enabled
                      ? () => context.go('/accounts/register/tenant')
                      : null,
                  child: const Text('Daftar sebagai tenant'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
