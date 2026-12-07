class AccountProfile {
  const AccountProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.dietaryRestrictions,
    required this.establishmentId,
    required this.publicNameMode,
    required this.showDietaryPreferences,
    required this.publicDietaryPreferences,
    this.phone,
    this.latitude,
    this.longitude,
    this.publicAlias,
    this.cnpj,
    this.zipCode,
    this.addressNumber,
    this.neighborhood,
    this.street,
    this.city,
    this.state,
    this.birthDate,
    this.legalName,
    this.addressComplement,
    this.description,
    this.category,
  });

  factory AccountProfile.fromJson(Map<String, dynamic> json) => AccountProfile(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: json['role'] as String,
    dietaryRestrictions:
        (json['dietaryRestrictions'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
    phone: json['phone'] as String?,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    cnpj: json['cnpj'] as String?,
    zipCode: json['zipCode'] as String?,
    addressNumber: json['addressNumber'] as String?,
    neighborhood: json['neighborhood'] as String?,
    street: json['street'] as String?,
    city: json['city'] as String?,
    state: json['state'] as String?,
    birthDate: json['birthDate'] as String?,
    legalName: json['legalName'] as String?,
    addressComplement: json['addressComplement'] as String?,
    establishmentId: json['establishmentId'] as String?,
    description: json['description'] as String?,
    category: json['category'] as String?,
    publicNameMode: json['publicNameMode'] as String? ?? 'FirstName',
    publicAlias: json['publicAlias'] as String?,
    showDietaryPreferences: json['showDietaryPreferences'] as bool? ?? false,
    publicDietaryPreferences:
        (json['publicDietaryPreferences'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
  );

  final String id;
  final String name;
  final String email;
  final String role;
  final List<String> dietaryRestrictions;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final String? cnpj;
  final String? zipCode;
  final String? addressNumber;
  final String? neighborhood;
  final String? street;
  final String? city;
  final String? state;
  final String? birthDate;
  final String? legalName;
  final String? addressComplement;
  final String? establishmentId;
  final String? description;
  final String? category;
  final String publicNameMode;
  final String? publicAlias;
  final bool showDietaryPreferences;
  final List<String> publicDietaryPreferences;
}
