// BidMitra — data models (server ke /api/app jawab se)
class Tender {
  final String id;
  final String title;
  final String? refNo;
  final String? org;
  final String? state;
  final String? district;
  final String sector;
  final String sectorLabel;
  final String portal;
  final String portalName;
  final String portalShort;
  final String? portalUrl;
  final int? valueInr;
  final int? emdInr;
  final DateTime? publishedAt;
  final DateTime? closingAt;
  final int? daysLeft;
  final DateTime? firstSeenAt;

  /// Guest/Free ke liye server details band karke bhejta hai — sirf naam khula.
  final bool locked;

  Tender({
    required this.id,
    required this.title,
    this.refNo,
    this.org,
    this.state,
    this.district,
    required this.sector,
    required this.sectorLabel,
    required this.portal,
    required this.portalName,
    required this.portalShort,
    this.portalUrl,
    this.valueInr,
    this.emdInr,
    this.publishedAt,
    this.closingAt,
    this.daysLeft,
    this.firstSeenAt,
    this.locked = false,
  });

  static DateTime? _dt(dynamic v) =>
      v == null ? null : DateTime.tryParse(v.toString());

  factory Tender.fromJson(Map<String, dynamic> j) => Tender(
        id: j['id'].toString(),
        title: (j['title'] ?? '').toString(),
        refNo: j['refNo']?.toString(),
        org: j['org']?.toString(),
        state: j['state']?.toString(),
        district: j['district']?.toString(),
        sector: (j['sector'] ?? 'other').toString(),
        sectorLabel: (j['sectorLabel'] ?? 'Others').toString(),
        portal: (j['portal'] ?? '').toString(),
        portalName: (j['portalName'] ?? '').toString(),
        portalShort: (j['portalShort'] ?? '').toString(),
        portalUrl: j['portalUrl']?.toString(),
        valueInr: (j['valueInr'] as num?)?.toInt(),
        emdInr: (j['emdInr'] as num?)?.toInt(),
        publishedAt: _dt(j['publishedAt']),
        closingAt: _dt(j['closingAt']),
        daysLeft: (j['daysLeft'] as num?)?.toInt(),
        firstSeenAt: _dt(j['firstSeenAt']),
        locked: j['locked'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'refNo': refNo,
        'org': org,
        'state': state,
        'district': district,
        'sector': sector,
        'sectorLabel': sectorLabel,
        'portal': portal,
        'portalName': portalName,
        'portalShort': portalShort,
        'portalUrl': portalUrl,
        'valueInr': valueInr,
        'emdInr': emdInr,
        'publishedAt': publishedAt?.toIso8601String(),
        'closingAt': closingAt?.toIso8601String(),
        'daysLeft': daysLeft,
        'firstSeenAt': firstSeenAt?.toIso8601String(),
        'locked': locked,
      };

  String get place {
    final parts = <String>[
      if (district != null && district!.isNotEmpty) district!,
      if (state != null && state!.isNotEmpty) state!,
    ];
    return parts.join(', ');
  }
}

class AppStats {
  final int totalLive;
  final int todayNew;
  final int closingSoon;
  final int statesCovered;
  final int districtsCovered;
  AppStats({
    required this.totalLive,
    required this.todayNew,
    required this.closingSoon,
    required this.statesCovered,
    required this.districtsCovered,
  });
  factory AppStats.fromJson(Map<String, dynamic> j) => AppStats(
        totalLive: (j['totalLive'] as num).toInt(),
        todayNew: (j['todayNew'] as num).toInt(),
        closingSoon: (j['closingSoon'] as num).toInt(),
        statesCovered: (j['statesCovered'] as num).toInt(),
        districtsCovered: (j['districtsCovered'] as num).toInt(),
      );
}

class MetaItem {
  final String name;
  final int count;
  MetaItem(this.name, this.count);
  factory MetaItem.fromJson(Map<String, dynamic> j) =>
      MetaItem((j['name'] ?? '').toString(), (j['count'] as num? ?? 0).toInt());
}

class SectorItem {
  final String key;
  final String label;
  final int count;
  SectorItem(this.key, this.label, this.count);
  factory SectorItem.fromJson(Map<String, dynamic> j) => SectorItem(
      (j['key'] ?? '').toString(),
      (j['label'] ?? '').toString(),
      (j['count'] as num? ?? 0).toInt());
}

class AppMeta {
  final List<MetaItem> states;
  final List<MetaItem> districts;
  final List<SectorItem> sectors;
  final List<SectorItem> sources;

  /// Rajya ke hisaab se jile / city (pasand wali chips ke liye)
  final Map<String, List<MetaItem>> districtsByState;
  final Map<String, List<MetaItem>> citiesByState;
  AppMeta(
      {required this.states,
      required this.districts,
      required this.sectors,
      this.sources = const [],
      this.districtsByState = const {},
      this.citiesByState = const {}});
  static Map<String, List<MetaItem>> _byState(dynamic v) {
    if (v is! Map) return const {};
    return v.map((k, val) => MapEntry(
        k.toString(),
        ((val as List?) ?? [])
            .map((e) => MetaItem.fromJson(e as Map<String, dynamic>))
            .toList()));
  }

  factory AppMeta.fromJson(Map<String, dynamic> j) => AppMeta(
        states: ((j['states'] as List?) ?? [])
            .map((e) => MetaItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        districts: ((j['districts'] as List?) ?? [])
            .map((e) => MetaItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        sources: ((j['sources'] as List?) ?? [])
            .map((e) => SectorItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        sectors: ((j['sectors'] as List?) ?? [])
            .map((e) => SectorItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        districtsByState: _byState(j['districtsByState']),
        citiesByState: _byState(j['citiesByState']),
      );
}

/// Upyogkarta ki location pasand — rajya / jila / city.
/// null matlab pasand abhi set hi nahi hui (naye upyogkarta).
class LocPrefs {
  final bool allIndia;
  final List<String> states;
  final bool allDistricts;
  final List<String> districts;
  final bool allCities;
  final List<String> cities;
  const LocPrefs({
    this.allIndia = true,
    this.states = const [],
    this.allDistricts = true,
    this.districts = const [],
    this.allCities = true,
    this.cities = const [],
  });
  factory LocPrefs.fromJson(Map<String, dynamic> j) => LocPrefs(
        allIndia: j['allIndia'] == true,
        states: ((j['states'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        allDistricts: j['allDistricts'] == true,
        districts: ((j['districts'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        allCities: j['allCities'] == true,
        cities: ((j['cities'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
  Map<String, dynamic> toJson() => {
        'allIndia': allIndia,
        'states': states,
        'allDistricts': allDistricts,
        'districts': districts,
        'allCities': allCities,
        'cities': cities,
      };

  /// Ek-pankti saar — Profile/Home me dikhane ke liye
  String get summary {
    if (allIndia) return 'Pure Bharat';
    final parts = <String>[];
    if (states.isNotEmpty) {
      parts.add(states.length <= 2
          ? states.join(', ')
          : '${states.length} rajya');
    }
    if (!allDistricts && districts.isNotEmpty) {
      parts.add(districts.length <= 2
          ? districts.join(', ')
          : '${districts.length} jile');
    }
    if (!allCities && cities.isNotEmpty) {
      parts.add(
          cities.length <= 2 ? cities.join(', ') : '${cities.length} city');
    }
    return parts.isEmpty ? 'Pure Bharat' : parts.join(' • ');
  }
}

/// Login kiya hua upyogkarta (server /api/app/me se)
class AppUser {
  final String number;
  final String name;
  final String firmName;
  final String gstin;
  final String pan;
  final String city;
  final String state;
  final List<String> sectors;
  final LocPrefs? locPrefs;
  final String turnoverBand;
  final String plan;
  final bool hasPassword;

  const AppUser({
    required this.number,
    this.name = '',
    this.firmName = '',
    this.gstin = '',
    this.pan = '',
    this.city = '',
    this.state = '',
    this.sectors = const [],
    this.locPrefs,
    this.turnoverBand = '',
    this.plan = 'free',
    this.hasPassword = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        number: (j['number'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        firmName: (j['firmName'] ?? '').toString(),
        gstin: (j['gstin'] ?? '').toString(),
        pan: (j['pan'] ?? '').toString(),
        city: (j['city'] ?? '').toString(),
        state: (j['state'] ?? '').toString(),
        sectors: ((j['sectors'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        locPrefs: j['locPrefs'] is Map<String, dynamic>
            ? LocPrefs.fromJson(j['locPrefs'] as Map<String, dynamic>)
            : null,
        turnoverBand: (j['turnoverBand'] ?? '').toString(),
        plan: (j['plan'] ?? 'free').toString(),
        hasPassword: j['hasPassword'] == true,
      );

  Map<String, dynamic> toJson() => {
        'number': number,
        'name': name,
        'firmName': firmName,
        'gstin': gstin,
        'pan': pan,
        'city': city,
        'state': state,
        'sectors': sectors,
        'locPrefs': locPrefs?.toJson(),
        'turnoverBand': turnoverBand,
        'plan': plan,
        'hasPassword': hasPassword,
      };

  String get displayName => firmName.isNotEmpty
      ? firmName
      : (name.isNotEmpty ? name : 'BidMitra User');
}
