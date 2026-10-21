import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/institution_model.dart';

class InstitutionService {
  final ApiDataService? _apiDataService;
  List<InstitutionModel> _cachedInstitutions = [];

  InstitutionService({ApiDataService? apiDataService})
      : _apiDataService = apiDataService;

  ApiDataService get _effectiveApi => _apiDataService ?? ApiDataService();

  /// Default curated list of financial institutions with country codes and types
  static final List<InstitutionModel> defaultInstitutions = [
    // Cash
    InstitutionModel(id: 'inst_cash', name: 'Cash', code: 'CASH', type: 'cash', countryCode: 'ID', itemOrder: 1),

    // Indonesian Major Banks
    InstitutionModel(id: 'inst_bca', name: 'Bank Central Asia (BCA)', code: 'BCA', type: 'bank', countryCode: 'ID', itemOrder: 2),
    InstitutionModel(id: 'inst_mandiri', name: 'Bank Mandiri', code: 'MANDIRI', type: 'bank', countryCode: 'ID', itemOrder: 3),
    InstitutionModel(id: 'inst_bri', name: 'Bank Rakyat Indonesia (BRI)', code: 'BRI', type: 'bank', countryCode: 'ID', itemOrder: 4),
    InstitutionModel(id: 'inst_bni', name: 'Bank Negara Indonesia (BNI)', code: 'BNI', type: 'bank', countryCode: 'ID', itemOrder: 5),
    InstitutionModel(id: 'inst_bsi', name: 'Bank Syariah Indonesia (BSI)', code: 'BSI', type: 'bank', countryCode: 'ID', itemOrder: 6),
    InstitutionModel(id: 'inst_jago', name: 'Bank Jago', code: 'JAGO', type: 'bank', countryCode: 'ID', itemOrder: 7),
    InstitutionModel(id: 'inst_cimb', name: 'CIMB Niaga', code: 'CIMB', type: 'bank', countryCode: 'ID', itemOrder: 8),
    InstitutionModel(id: 'inst_permata', name: 'Permata Bank', code: 'PERMATA', type: 'bank', countryCode: 'ID', itemOrder: 9),

    // Indonesian E-Wallets
    InstitutionModel(id: 'inst_gopay', name: 'GoPay', code: 'GOPAY', type: 'ewallet', countryCode: 'ID', itemOrder: 10),
    InstitutionModel(id: 'inst_ovo', name: 'OVO', code: 'OVO', type: 'ewallet', countryCode: 'ID', itemOrder: 11),
    InstitutionModel(id: 'inst_dana', name: 'DANA', code: 'DANA', type: 'ewallet', countryCode: 'ID', itemOrder: 12),
    InstitutionModel(id: 'inst_shopee', name: 'ShopeePay', code: 'SHOPEEPAY', type: 'ewallet', countryCode: 'ID', itemOrder: 13),
    InstitutionModel(id: 'inst_linkaja', name: 'LinkAja', code: 'LINKAJA', type: 'ewallet', countryCode: 'ID', itemOrder: 14),

    // US / Global Major Banks & Providers
    InstitutionModel(id: 'inst_chase', name: 'JPMorgan Chase', code: 'CHASE', type: 'bank', countryCode: 'US', itemOrder: 20),
    InstitutionModel(id: 'inst_bofa', name: 'Bank of America', code: 'BOFA', type: 'bank', countryCode: 'US', itemOrder: 21),
    InstitutionModel(id: 'inst_wells', name: 'Wells Fargo', code: 'WELLS', type: 'bank', countryCode: 'US', itemOrder: 22),
    InstitutionModel(id: 'inst_citi', name: 'Citibank', code: 'CITI', type: 'bank', countryCode: 'US', itemOrder: 23),
    InstitutionModel(id: 'inst_paypal', name: 'PayPal', code: 'PAYPAL', type: 'ewallet', countryCode: 'GLOBAL', itemOrder: 24),
  ];

  /// Fetch institutions from remote backend API with fallback to curated defaults
  Future<List<InstitutionModel>> fetchInstitutions({String countryCode = 'ID'}) async {
    try {
      final remoteList = await _effectiveApi.getInstitutions();
      if (remoteList.isNotEmpty) {
        _cachedInstitutions = remoteList.map((m) => InstitutionModel.fromJson(m)).toList();
      }
    } catch (_) {
      // Use defaults if backend request fails
    }

    if (_cachedInstitutions.isEmpty) {
      _cachedInstitutions = List.from(defaultInstitutions);
    }

    return getPrioritizedInstitutions(countryCode: countryCode);
  }

  /// Return institutions sorted by priority for the specified country
  List<InstitutionModel> getPrioritizedInstitutions({String countryCode = 'ID'}) {
    final list = _cachedInstitutions.isNotEmpty ? _cachedInstitutions : defaultInstitutions;
    final normalizedCountry = countryCode.toUpperCase();

    final prioritized = List<InstitutionModel>.from(list);
    prioritized.sort((a, b) {
      // Cash always first
      if (a.type == 'cash' && b.type != 'cash') return -1;
      if (b.type == 'cash' && a.type != 'cash') return 1;

      // Primary country match
      final aMatchesCountry = a.countryCode == normalizedCountry;
      final bMatchesCountry = b.countryCode == normalizedCountry;

      if (aMatchesCountry && !bMatchesCountry) return -1;
      if (!aMatchesCountry && bMatchesCountry) return 1;

      // Sort by itemOrder
      return a.itemOrder.compareTo(b.itemOrder);
    });

    return prioritized;
  }

  /// Filter institutions by pocket type ('bank', 'ewallet', 'cash')
  List<InstitutionModel> getInstitutionsByType(String type, {String countryCode = 'ID'}) {
    final all = getPrioritizedInstitutions(countryCode: countryCode);
    if (type.toLowerCase() == 'cash') {
      return all.where((i) => i.type == 'cash').toList();
    }
    return all.where((i) => i.type.toLowerCase() == type.toLowerCase() || i.type == 'other').toList();
  }

  /// Get institution by name or code
  InstitutionModel? findByName(String name) {
    final all = _cachedInstitutions.isNotEmpty ? _cachedInstitutions : defaultInstitutions;
    final lower = name.toLowerCase().trim();
    for (final inst in all) {
      if (inst.name.toLowerCase() == lower ||
          inst.code.toLowerCase() == lower ||
          inst.name.toLowerCase().contains(lower) ||
          lower.contains(inst.name.toLowerCase())) {
        return inst;
      }
    }
    return null;
  }
}
