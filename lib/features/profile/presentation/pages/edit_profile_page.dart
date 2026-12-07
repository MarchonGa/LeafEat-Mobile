import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:leafeat_mobile/core/input/date_input_formatter.dart';
import 'package:leafeat_mobile/core/input/account_phone_field.dart';
import 'package:leafeat_mobile/features/map/presentation/pages/location_picker_page.dart';
import 'package:leafeat_mobile/core/input/document_input_formatter.dart';
import 'package:leafeat_mobile/app/session/app_session.dart';
import 'package:leafeat_mobile/core/theme/app_colors.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/restaurant_classification.dart';
import 'package:leafeat_mobile/features/profile/data/account_profile.dart';
import 'package:leafeat_mobile/features/profile/data/profile_repository.dart';
import 'package:leafeat_mobile/features/profile/presentation/pages/change_password_page.dart';
import 'package:leafeat_mobile/features/profile/presentation/pages/public_profile_settings_page.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _birthDate = TextEditingController();
  final _legalName = TextEditingController();
  final _addressComplement = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _cnpj = TextEditingController();
  final _zipCode = TextEditingController();
  final _addressNumber = TextEditingController();
  final _neighborhood = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _category = TextEditingController();
  final _description = TextEditingController();

  AccountProfile? _profile;
  bool _initialized = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _restaurantDietaryProfile =
      RestaurantClassification.dietaryProfiles.first;
  final Set<String> _restaurantCuisineTypes = {};

  bool get _isRestaurant =>
      AppSessionScope.read(context).mode == UserMode.restaurant;

  ProfileRepository? _repository() {
    final session = AppSessionScope.read(context);
    return session.token == null
        ? null
        : ProfileRepository(session.apiClient, session.token!);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _load();
  }

  Future<void> _load() async {
    final repository = _repository();
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = 'Faça login para editar o perfil.';
      });
      return;
    }
    try {
      final profile = await repository.profile();
      if (!mounted) return;
      _apply(profile);
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  void _apply(AccountProfile profile) {
    _profile = profile;
    _name.text = profile.name;
    _birthDate.text = profile.birthDate?.split('-').reversed.join('/') ?? '';
    _legalName.text = profile.legalName ?? '';
    _addressComplement.text = profile.addressComplement ?? '';
    _email.text = profile.email;
    _phone.text = profile.phone ?? '';
    _cnpj.text = const DocumentInputFormatter.cnpj().format(profile.cnpj ?? '');
    _zipCode.text = const DocumentInputFormatter.cep().format(profile.zipCode ?? '');
    _addressNumber.text = profile.addressNumber ?? '';
    _neighborhood.text = profile.neighborhood ?? '';
    _street.text = profile.street ?? '';
    _city.text = profile.city ?? '';
    _state.text = profile.state ?? '';
    final profiles = RestaurantClassification.selectedFrom(
      profile.category,
      RestaurantClassification.dietaryProfiles,
    );
    _restaurantDietaryProfile = profiles.isEmpty
        ? RestaurantClassification.dietaryProfiles.first
        : profiles.first;
    _restaurantCuisineTypes
      ..clear()
      ..addAll(
        RestaurantClassification.selectedFrom(
          profile.category,
          RestaurantClassification.cuisineTypes,
        ),
      );
    _category.text = RestaurantClassification.additionalFrom(profile.category);
    _description.text = profile.description ?? '';
  }

  Future<void> _editLocation() async {
    final profile = _profile;
    if (profile == null) return;
    if (_zipCode.text.replaceAll(RegExp(r'\D'), '') != (profile.zipCode ?? '').replaceAll(RegExp(r'\D'), '') ||
        _addressNumber.text.trim() != (profile.addressNumber ?? '') ||
        _neighborhood.text.trim() != (profile.neighborhood ?? '') ||
        _street.text.trim() != (profile.street ?? '') ||
        _city.text.trim() != (profile.city ?? '') ||
        _state.text.trim().toUpperCase() != (profile.state ?? '') ||
        _addressComplement.text.trim() != (profile.addressComplement ?? '')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salve o novo endereço antes de publicar a localização.')));
      return;
    }
    final updated = await Navigator.of(context).push<AccountProfile>(
      MaterialPageRoute(builder: (_) => LocationPickerPage(profile: profile)),
    );
    if (mounted && updated != null) setState(() => _profile = updated);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final repository = _repository();
    if (repository == null) return;

    setState(() => _saving = true);
    try {
      final profile = _isRestaurant
          ? await repository.updateRestaurant({
              'businessName': _name.text.trim(),
              'legalName': _legalName.text.trim(),
              'addressComplement': _addressComplement.text.trim(),
              'email': _email.text.trim(),
              if (_phone.text.isNotEmpty) 'phone': _phone.text,
              'cnpj': _cnpj.text.trim(),
              'zipCode': _zipCode.text.trim(),
              'addressNumber': _addressNumber.text.trim(),
              'neighborhood': _neighborhood.text.trim(),
              'street': _street.text.trim(),
              'city': _city.text.trim(),
              'state': _state.text.trim().toUpperCase(),
              'category': RestaurantClassification.encode(
                dietaryProfile: _restaurantDietaryProfile,
                cuisineTypes: _restaurantCuisineTypes,
                additionalCategory: _category.text,
              ),
              'description': _description.text.trim(),
            })
          : await repository.updateCustomer({
              'name': _name.text.trim(),
              'birthDate': _birthDate.text.trim().split('/').reversed.join('-'),
              'email': _email.text.trim(),
              if (_phone.text.isNotEmpty) 'phone': _phone.text,
              'publicNameMode': _profile?.publicNameMode ?? 'FirstName',
              'publicAlias': _profile?.publicAlias,
              'showDietaryPreferences':
                  _profile?.showDietaryPreferences ?? false,
              'publicDietaryPreferences':
                  _profile?.publicDietaryPreferences ?? const [],
            });
      if (!mounted) return;
      final session = AppSessionScope.read(context);
      final currentUser = session.user;
      if (currentUser != null) {
        await session.updateUser(
          currentUser.copyWith(
            name: profile.name,
            email: profile.email,
            dietaryRestrictions: profile.dietaryRestrictions,
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado com sucesso.')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _birthDateRule(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final iso = value.split('/').reversed.join('-');
    final date = DateTime.tryParse(iso);
    if (date == null || date.year < 1900 || date.isAfter(DateTime.now()) ||
        date.toIso8601String().substring(0, 10) != iso) return 'Informe uma data válida.';
    return null;
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Campo obrigatório.' : null;

  String? _emailValidator(String? value) {
    if (_required(value) != null) return 'Campo obrigatório.';
    if (!value!.contains('@') || !value.contains('.')) {
      return 'Informe um e-mail válido.';
    }
    return null;
  }

  String? _digits(String? value, int length, String label) {
    if (_required(value) != null) return 'Campo obrigatório.';
    final digits = value!.replaceAll(RegExp(r'\D'), '');
    return digits.length == length
        ? null
        : '$label deve conter $length números.';
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _birthDate,
      _legalName,
      _addressComplement,
      _email,
      _phone,
      _cnpj,
      _zipCode,
      _addressNumber,
      _neighborhood,
      _street,
      _city,
      _state,
      _category,
      _description,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = _isRestaurant;
    return Scaffold(
      appBar: AppBar(
        title: Text(restaurant ? 'Editar restaurante' : 'Editar perfil'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
      bottomNavigationBar: _loading ? null : SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Salvando...' : 'Salvar alterações'),
                  ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: ListTile(
                        leading: const Icon(Icons.error_outline),
                        title: Text(_error!),
                        trailing: IconButton(
                          tooltip: 'Tentar novamente',
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                        ),
                      ),
                    ),
                  _field(
                    _name,
                    restaurant ? 'Nome do estabelecimento' : 'Nome',
                    validator: _required,
                  ),
                  _field(
                    _email,
                    'E-mail',
                    validator: _emailValidator,
                    keyboardType: TextInputType.emailAddress,
                    helperText: 'Privado — não aparece no perfil público.',
                  ),
                  if (!restaurant) _field(_birthDate, 'Data de nascimento (opcional)', validator: _birthDateRule, keyboardType: TextInputType.number, inputFormatters: [DateInputFormatter()], helperText: 'dd/mm/aaaa · Privado'),
                  AccountPhoneField(key: ValueKey(_profile?.phone), controller: _phone, required: false),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.lock_outline),
                      title: const Text('Alterar senha'),
                      subtitle: const Text(
                        'Confirme a senha atual antes de definir uma nova.',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ChangePasswordPage(),
                        ),
                      ),
                    ),
                  ),
                  if (!restaurant)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.public),
                        title: const Text('Perfil público e privacidade'),
                        subtitle: const Text(
                          'Escolha nome, apelido, anonimato e preferências públicas.',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PublicProfileSettingsPage(),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (restaurant) ...[
                    _field(_legalName, 'Razão social', validator: (value) => _required(value) ?? (value!.trim().length > 160 ? 'Máximo de 160 caracteres.' : null)),
                    _field(
                      _cnpj,
                      'CNPJ público',
                      validator: (value) => _digits(value, 14, 'O CNPJ'),
                      inputFormatters: const [DocumentInputFormatter.cnpj()],
                      keyboardType: TextInputType.number,
                    ),
                    _field(
                      _zipCode,
                      'CEP',
                      validator: (value) => _digits(value, 8, 'O CEP'),
                      inputFormatters: const [DocumentInputFormatter.cep()],
                      keyboardType: TextInputType.number,
                    ),
                    _field(_addressNumber, 'Número', validator: _required),
                    _field(_addressComplement, 'Complemento (opcional)', validator: (value) => (value ?? '').trim().length > 120 ? 'Máximo de 120 caracteres.' : null),
                    _field(_street, 'Rua / logradouro', validator: _required),
                    _field(_neighborhood, 'Bairro', validator: _required),
                    _field(_city, 'Cidade', validator: _required),
                    _field(_state, 'UF (ex.: CE)', validator: _required),
                    ListTile(
                      leading: Icon(_profile?.latitude != null && _profile?.longitude != null
                          ? Icons.location_on : Icons.location_off_outlined),
                      title: const Text('Localização no mapa'),
                      subtitle: Text(_profile?.latitude != null && _profile?.longitude != null
                          ? 'Localização publicada. Toque para conferir ou alterar.'
                          : 'Localização pendente. Salve o endereço e toque aqui para publicar o marcador.'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _profile == null || _saving ? null : _editLocation,
                    ),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Perfil do cardápio',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _restaurantDietaryProfile,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        helperText:
                            'Informação autodeclarada pelo estabelecimento.',
                      ),
                      items: RestaurantClassification.dietaryProfiles
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) => setState(() {
                        if (value != null) {
                          _restaurantDietaryProfile = value;
                        }
                      }),
                    ),
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Tipos de cozinha',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: RestaurantClassification.cuisineTypes
                            .map(
                              (item) => FilterChip(
                                label: Text(item),
                                selected: _restaurantCuisineTypes.contains(
                                  item,
                                ),
                                onSelected: (selected) => setState(() {
                                  selected
                                      ? _restaurantCuisineTypes.add(item)
                                      : _restaurantCuisineTypes.remove(item);
                                }),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _field(_category, 'Outra especialidade (opcional)'),
                    _field(
                      _description,
                      'Descrição pública',
                      validator: _required,
                      maxLines: 4,
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    FormFieldValidator<String>? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? helperText,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          helperText: helperText,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
