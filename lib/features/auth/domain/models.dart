enum UserRole {
  seeker,
  landlord,
  caretaker;

  static UserRole? fromString(String? value) {
    if (value == null) return null;
    return UserRole.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UserRole.seeker,
    );
  }
}

enum VacancyStatus {
  vacant,
  underOffer,
  taken;

  String get dbValue => switch (this) {
        VacancyStatus.vacant => 'vacant',
        VacancyStatus.underOffer => 'under_offer',
        VacancyStatus.taken => 'taken',
      };

  static VacancyStatus fromDb(String value) => switch (value) {
        'under_offer' => VacancyStatus.underOffer,
        'taken' => VacancyStatus.taken,
        _ => VacancyStatus.vacant,
      };

  String get label => switch (this) {
        VacancyStatus.vacant => 'Vacant',
        VacancyStatus.underOffer => 'Under offer',
        VacancyStatus.taken => 'Taken',
      };
}

enum WaterType {
  council,
  borehole,
  both,
  other;

  String get dbValue => name;

  static WaterType fromDb(String value) => WaterType.values.firstWhere(
        (e) => e.name == value,
        orElse: () => WaterType.council,
      );

  String get label => switch (this) {
        WaterType.council => 'Council',
        WaterType.borehole => 'Borehole',
        WaterType.both => 'Council + borehole',
        WaterType.other => 'Other',
      };
}

enum PowerType {
  kplcPostpaid,
  prepaid,
  other;

  String get dbValue => switch (this) {
        PowerType.kplcPostpaid => 'kplc_postpaid',
        PowerType.prepaid => 'prepaid',
        PowerType.other => 'other',
      };

  static PowerType fromDb(String value) => switch (value) {
        'kplc_postpaid' => PowerType.kplcPostpaid,
        'other' => PowerType.other,
        _ => PowerType.prepaid,
      };

  String get label => switch (this) {
        PowerType.kplcPostpaid => 'KPLC postpaid',
        PowerType.prepaid => 'Prepaid',
        PowerType.other => 'Other',
      };
}

enum PrimaryContact {
  landlord,
  caretaker;

  String get dbValue => name;

  static PrimaryContact fromDb(String value) =>
      value == 'caretaker' ? PrimaryContact.caretaker : PrimaryContact.landlord;
}

enum ReportReason {
  fakeListing,
  alreadyTaken,
  wrongPhotos,
  asksPayBeforeView,
  suspectedAgent,
  other;

  String get dbValue => switch (this) {
        ReportReason.fakeListing => 'fake_listing',
        ReportReason.alreadyTaken => 'already_taken',
        ReportReason.wrongPhotos => 'wrong_photos',
        ReportReason.asksPayBeforeView => 'asks_pay_before_view',
        ReportReason.suspectedAgent => 'suspected_agent',
        ReportReason.other => 'other',
      };

  String get label => switch (this) {
        ReportReason.fakeListing => 'Fake listing',
        ReportReason.alreadyTaken => 'Already taken',
        ReportReason.wrongPhotos => 'Photos do not match',
        ReportReason.asksPayBeforeView => 'Asked to pay before viewing',
        ReportReason.suspectedAgent => 'Looks like an agency / broker',
        ReportReason.other => 'Other',
      };
}

class Profile {
  const Profile({
    required this.id,
    required this.phone,
    required this.fullName,
    this.role,
  });

  final String id;
  final String phone;
  final String fullName;
  final UserRole? role;

  bool get needsRole => role == null;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      phone: (json['phone'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      role: UserRole.fromString(json['role'] as String?),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone': phone,
        'full_name': fullName,
        'role': role?.name,
      };
}

class NairobiEstate {
  const NairobiEstate({
    required this.id,
    required this.name,
    required this.slug,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String slug;
  final int sortOrder;

  factory NairobiEstate.fromJson(Map<String, dynamic> json) {
    return NairobiEstate(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class UnitMedia {
  const UnitMedia({
    required this.id,
    required this.unitId,
    required this.storagePath,
    required this.mediaType,
    required this.sortOrder,
    this.publicUrl,
  });

  final String id;
  final String unitId;
  final String storagePath;
  final String mediaType;
  final int sortOrder;
  final String? publicUrl;

  bool get isVideo => mediaType == 'video';

  factory UnitMedia.fromJson(Map<String, dynamic> json, {String? publicUrl}) {
    return UnitMedia(
      id: json['id'] as String,
      unitId: json['unit_id'] as String,
      storagePath: json['storage_path'] as String,
      mediaType: (json['media_type'] as String?) ?? 'image',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      publicUrl: publicUrl,
    );
  }
}

class PropertySummary {
  const PropertySummary({
    required this.id,
    required this.name,
    required this.landlordId,
    required this.estateId,
    required this.landmark,
    required this.primaryContact,
    this.estateName,
    this.landlordPhone,
    this.landlordName,
    this.caretakerPhone,
    this.caretakerName,
  });

  final String id;
  final String name;
  final String landlordId;
  final String estateId;
  final String landmark;
  final PrimaryContact primaryContact;
  final String? estateName;
  final String? landlordPhone;
  final String? landlordName;
  final String? caretakerPhone;
  final String? caretakerName;

  String? get contactPhone {
    if (primaryContact == PrimaryContact.caretaker &&
        caretakerPhone != null &&
        caretakerPhone!.isNotEmpty) {
      return caretakerPhone;
    }
    return landlordPhone;
  }

  String get contactLabel {
    if (primaryContact == PrimaryContact.caretaker &&
        caretakerPhone != null &&
        caretakerPhone!.isNotEmpty) {
      return caretakerName?.isNotEmpty == true ? caretakerName! : 'Caretaker';
    }
    return landlordName?.isNotEmpty == true ? landlordName! : 'Landlord';
  }

  factory PropertySummary.fromJson(Map<String, dynamic> json) {
    final estate = json['nairobi_estates'];
    final landlord = json['landlord'];
    final caretakers = json['property_caretakers'] as List<dynamic>?;
    Map<String, dynamic>? caretakerProfile;
    if (caretakers != null && caretakers.isNotEmpty) {
      final first = caretakers.first as Map<String, dynamic>;
      caretakerProfile = first['caretaker'] as Map<String, dynamic>?;
    }

    return PropertySummary(
      id: json['id'] as String,
      name: json['name'] as String,
      landlordId: json['landlord_id'] as String,
      estateId: json['estate_id'] as String,
      landmark: (json['landmark'] as String?) ?? '',
      primaryContact: PrimaryContact.fromDb(
        (json['primary_contact'] as String?) ?? 'landlord',
      ),
      estateName: estate is Map<String, dynamic>
          ? estate['name'] as String?
          : null,
      landlordPhone: landlord is Map<String, dynamic>
          ? landlord['phone'] as String?
          : null,
      landlordName: landlord is Map<String, dynamic>
          ? landlord['full_name'] as String?
          : null,
      caretakerPhone: caretakerProfile?['phone'] as String?,
      caretakerName: caretakerProfile?['full_name'] as String?,
    );
  }
}

class RentalUnit {
  const RentalUnit({
    required this.id,
    required this.propertyId,
    required this.label,
    required this.bedrooms,
    required this.rentKes,
    required this.depositMonths,
    required this.waterType,
    required this.powerType,
    required this.amenities,
    required this.vacancyStatus,
    required this.vacancyUpdatedAt,
    required this.description,
    this.property,
    this.media = const [],
  });

  final String id;
  final String propertyId;
  final String label;
  final int bedrooms;
  final int rentKes;
  final double depositMonths;
  final WaterType waterType;
  final PowerType powerType;
  final List<String> amenities;
  final VacancyStatus vacancyStatus;
  final DateTime vacancyUpdatedAt;
  final String description;
  final PropertySummary? property;
  final List<UnitMedia> media;

  String? get coverUrl {
    for (final item in media) {
      if (!item.isVideo && item.publicUrl != null) return item.publicUrl;
    }
    return media.isNotEmpty ? media.first.publicUrl : null;
  }

  factory RentalUnit.fromJson(
    Map<String, dynamic> json, {
    List<UnitMedia> media = const [],
  }) {
    final amenitiesRaw = json['amenities'];
    final amenities = amenitiesRaw is List
        ? amenitiesRaw.map((e) => e.toString()).toList()
        : <String>[];

    PropertySummary? property;
    final propertyJson = json['properties'];
    if (propertyJson is Map<String, dynamic>) {
      property = PropertySummary.fromJson(propertyJson);
    }

    return RentalUnit(
      id: json['id'] as String,
      propertyId: json['property_id'] as String,
      label: json['label'] as String,
      bedrooms: (json['bedrooms'] as num).toInt(),
      rentKes: (json['rent_kes'] as num).toInt(),
      depositMonths: (json['deposit_months'] as num?)?.toDouble() ?? 1,
      waterType: WaterType.fromDb((json['water_type'] as String?) ?? 'council'),
      powerType: PowerType.fromDb((json['power_type'] as String?) ?? 'prepaid'),
      amenities: amenities,
      vacancyStatus: VacancyStatus.fromDb(
        (json['vacancy_status'] as String?) ?? 'vacant',
      ),
      vacancyUpdatedAt: DateTime.parse(json['vacancy_updated_at'] as String),
      description: (json['description'] as String?) ?? '',
      property: property,
      media: media,
    );
  }
}

class BrowseFilters {
  const BrowseFilters({
    this.estateId,
    this.minRent,
    this.maxRent,
    this.bedrooms,
  });

  final String? estateId;
  final int? minRent;
  final int? maxRent;
  final int? bedrooms;

  BrowseFilters copyWith({
    String? estateId,
    int? minRent,
    int? maxRent,
    int? bedrooms,
    bool clearEstate = false,
    bool clearBedrooms = false,
  }) {
    return BrowseFilters(
      estateId: clearEstate ? null : (estateId ?? this.estateId),
      minRent: minRent ?? this.minRent,
      maxRent: maxRent ?? this.maxRent,
      bedrooms: clearBedrooms ? null : (bedrooms ?? this.bedrooms),
    );
  }
}

class CaretakerInvite {
  const CaretakerInvite({
    required this.id,
    required this.code,
    required this.propertyId,
    required this.status,
    required this.expiresAt,
    this.caretakerPhone,
  });

  final String id;
  final String code;
  final String propertyId;
  final String status;
  final DateTime expiresAt;
  final String? caretakerPhone;

  factory CaretakerInvite.fromJson(Map<String, dynamic> json) {
    return CaretakerInvite(
      id: json['id'] as String,
      code: json['code'] as String,
      propertyId: json['property_id'] as String,
      status: json['status'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      caretakerPhone: json['caretaker_phone'] as String?,
    );
  }
}
