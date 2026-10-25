import 'package:peggy/data/datasources/remote/api_data_service.dart';
import 'package:peggy/data/models/merchant_model.dart';
import 'package:peggy/domain/services/smart_merchant_normalizer.dart';

class MerchantService {
  final ApiDataService? _apiDataService;

  MerchantService({ApiDataService? apiDataService})
      : _apiDataService = apiDataService;

  ApiDataService get _effectiveApi => _apiDataService ?? ApiDataService();

  // Region-based curated catalogues
  static final Map<String, List<MerchantModel>> _regionalMerchants = {
    'ID': [
      // Food & Dining
      MerchantModel(id: 'id_food_1', name: 'Starbucks', normalizedName: 'starbucks', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_2', name: "McDonald's", normalizedName: 'mcdonalds', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_3', name: 'KFC', normalizedName: 'kfc', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_4', name: 'Indomaret', normalizedName: 'indomaret', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_5', name: 'Alfamart', normalizedName: 'alfamart', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_6', name: 'GoFood', normalizedName: 'gofood', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_7', name: 'GrabFood', normalizedName: 'grabfood', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_8', name: 'Kopi Kenangan', normalizedName: 'kopi kenangan', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_9', name: 'Fore Coffee', normalizedName: 'fore coffee', categoryId: 'food', countryCode: 'ID'),
      MerchantModel(id: 'id_food_10', name: 'HokBen', normalizedName: 'hokben', categoryId: 'food', countryCode: 'ID'),

      // Transportation
      MerchantModel(id: 'id_trans_1', name: 'Gojek', normalizedName: 'gojek', categoryId: 'transport', countryCode: 'ID'),
      MerchantModel(id: 'id_trans_2', name: 'Grab', normalizedName: 'grab', categoryId: 'transport', countryCode: 'ID'),
      MerchantModel(id: 'id_trans_3', name: 'Pertamina', normalizedName: 'pertamina', categoryId: 'transport', countryCode: 'ID'),
      MerchantModel(id: 'id_trans_4', name: 'Shell', normalizedName: 'shell', categoryId: 'transport', countryCode: 'ID'),
      MerchantModel(id: 'id_trans_5', name: 'KAI Commuter', normalizedName: 'kai commuter', categoryId: 'transport', countryCode: 'ID'),
      MerchantModel(id: 'id_trans_6', name: 'Bluebird', normalizedName: 'bluebird', categoryId: 'transport', countryCode: 'ID'),
      MerchantModel(id: 'id_trans_7', name: 'MRT Jakarta', normalizedName: 'mrt jakarta', categoryId: 'transport', countryCode: 'ID'),

      // Shopping & E-Commerce
      MerchantModel(id: 'id_shop_1', name: 'Tokopedia', normalizedName: 'tokopedia', categoryId: 'shopping', countryCode: 'ID'),
      MerchantModel(id: 'id_shop_2', name: 'Shopee', normalizedName: 'shopee', categoryId: 'shopping', countryCode: 'ID'),
      MerchantModel(id: 'id_shop_3', name: 'Blibli', normalizedName: 'blibli', categoryId: 'shopping', countryCode: 'ID'),
      MerchantModel(id: 'id_shop_4', name: 'Uniqlo', normalizedName: 'uniqlo', categoryId: 'shopping', countryCode: 'ID'),
      MerchantModel(id: 'id_shop_5', name: 'IKEA', normalizedName: 'ikea', categoryId: 'shopping', countryCode: 'ID'),
      MerchantModel(id: 'id_shop_6', name: 'Ace Hardware', normalizedName: 'ace hardware', categoryId: 'shopping', countryCode: 'ID'),

      // Entertainment & Subscriptions
      MerchantModel(id: 'id_ent_1', name: 'Cinema XXI', normalizedName: 'cinema xxi', categoryId: 'entertainment', countryCode: 'ID'),
      MerchantModel(id: 'id_ent_2', name: 'Netflix', normalizedName: 'netflix', categoryId: 'entertainment', countryCode: 'ID'),
      MerchantModel(id: 'id_ent_3', name: 'Spotify', normalizedName: 'spotify', categoryId: 'entertainment', countryCode: 'ID'),
      MerchantModel(id: 'id_ent_4', name: 'Steam', normalizedName: 'steam', categoryId: 'entertainment', countryCode: 'ID'),
      MerchantModel(id: 'id_ent_5', name: 'YouTube Premium', normalizedName: 'youtube premium', categoryId: 'entertainment', countryCode: 'ID'),

      // Utilities & Bills
      MerchantModel(id: 'id_util_1', name: 'PLN Listrik', normalizedName: 'pln listrik', categoryId: 'utilities', countryCode: 'ID'),
      MerchantModel(id: 'id_util_2', name: 'PDAM', normalizedName: 'pdam', categoryId: 'utilities', countryCode: 'ID'),
      MerchantModel(id: 'id_util_3', name: 'Telkom Indihome', normalizedName: 'telkom indihome', categoryId: 'utilities', countryCode: 'ID'),
      MerchantModel(id: 'id_util_4', name: 'BPJS Kesehatan', normalizedName: 'bpjs kesehatan', categoryId: 'utilities', countryCode: 'ID'),

      // Health
      MerchantModel(id: 'id_hlth_1', name: 'Apotek Kimia Farma', normalizedName: 'apotek kimia farma', categoryId: 'health', countryCode: 'ID'),
      MerchantModel(id: 'id_hlth_2', name: 'Halodoc', normalizedName: 'halodoc', categoryId: 'health', countryCode: 'ID'),
      MerchantModel(id: 'id_hlth_3', name: 'Alodokter', normalizedName: 'alodokter', categoryId: 'health', countryCode: 'ID'),
      MerchantModel(id: 'id_hlth_4', name: 'Apotek K24', normalizedName: 'apotek k24', categoryId: 'health', countryCode: 'ID'),

      // Investment & Finance
      MerchantModel(id: 'id_inv_1', name: 'Bibit', normalizedName: 'bibit', categoryId: 'investment', countryCode: 'ID'),
      MerchantModel(id: 'id_inv_2', name: 'Bareksa', normalizedName: 'bareksa', categoryId: 'investment', countryCode: 'ID'),
      MerchantModel(id: 'id_inv_3', name: 'Ajaib', normalizedName: 'ajaib', categoryId: 'investment', countryCode: 'ID'),
      MerchantModel(id: 'id_inv_4', name: 'Stockbit', normalizedName: 'stockbit', categoryId: 'investment', countryCode: 'ID'),

      // Income / Salary
      MerchantModel(id: 'id_inc_1', name: 'Company Payroll', normalizedName: 'company payroll', categoryId: 'salary', countryCode: 'ID'),
      MerchantModel(id: 'id_inc_2', name: 'Freelance Client', normalizedName: 'freelance client', categoryId: 'salary', countryCode: 'ID'),
    ],
    'GLOBAL': [
      MerchantModel(id: 'gl_food_1', name: 'Starbucks', normalizedName: 'starbucks', categoryId: 'food', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_food_2', name: "McDonald's", normalizedName: 'mcdonalds', categoryId: 'food', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_food_3', name: 'Uber Eats', normalizedName: 'uber eats', categoryId: 'food', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_trans_1', name: 'Uber', normalizedName: 'uber', categoryId: 'transport', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_trans_2', name: 'Lyft', normalizedName: 'lyft', categoryId: 'transport', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_shop_1', name: 'Amazon', normalizedName: 'amazon', categoryId: 'shopping', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_shop_2', name: 'Walmart', normalizedName: 'walmart', categoryId: 'shopping', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_ent_1', name: 'Netflix', normalizedName: 'netflix', categoryId: 'entertainment', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_ent_2', name: 'Spotify', normalizedName: 'spotify', categoryId: 'entertainment', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_util_1', name: 'Electric Utility', normalizedName: 'electric utility', categoryId: 'utilities', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_hlth_1', name: 'CVS Pharmacy', normalizedName: 'cvs pharmacy', categoryId: 'health', countryCode: 'GLOBAL'),
      MerchantModel(id: 'gl_inv_1', name: 'Robinhood', normalizedName: 'robinhood', categoryId: 'investment', countryCode: 'GLOBAL'),
    ],
  };

  /// Smart bidirectional auto-categorization based on merchant title/keywords
  String? inferCategoryForMerchant(String merchantTitle) {
    final query = merchantTitle.toLowerCase().trim();
    if (query.isEmpty) return null;

    // Direct match against known regional merchants
    for (final list in _regionalMerchants.values) {
      for (final m in list) {
        if (query == m.normalizedName ||
            query.contains(m.normalizedName) ||
            m.normalizedName.contains(query)) {
          return m.categoryId;
        }
      }
    }

    // Pattern & keyword matching rules
    if (query.contains('kopi') ||
        query.contains('coffee') ||
        query.contains('resto') ||
        query.contains('cafe') ||
        query.contains('burger') ||
        query.contains('pizza') ||
        query.contains('mart') ||
        query.contains('supermarket') ||
        query.contains('bakery') ||
        query.contains('food')) {
      return 'food';
    }

    if (query.contains('bensin') ||
        query.contains('spbu') ||
        query.contains('gas') ||
        query.contains('fuel') ||
        query.contains('parking') ||
        query.contains('parkir') ||
        query.contains('toll') ||
        query.contains('tol') ||
        query.contains('ojek') ||
        query.contains('taxi') ||
        query.contains('flight') ||
        query.contains('airline')) {
      return 'transport';
    }

    if (query.contains('listrik') ||
        query.contains('pdam') ||
        query.contains('air') ||
        query.contains('internet') ||
        query.contains('wifi') ||
        query.contains('pulsa') ||
        query.contains('indihome')) {
      return 'utilities';
    }

    if (query.contains('cinema') ||
        query.contains('bioskop') ||
        query.contains('movie') ||
        query.contains('game') ||
        query.contains('ticket') ||
        query.contains('concert')) {
      return 'entertainment';
    }

    if (query.contains('apotek') ||
        query.contains('pharmacy') ||
        query.contains('klinik') ||
        query.contains('hospital') ||
        query.contains('dokter') ||
        query.contains('medis')) {
      return 'health';
    }

    if (query.contains('mall') ||
        query.contains('store') ||
        query.contains('shop') ||
        query.contains('fashion') ||
        query.contains('baju')) {
      return 'shopping';
    }

    if (query.contains('gaji') ||
        query.contains('salary') ||
        query.contains('payroll') ||
        query.contains('honor') ||
        query.contains('fee')) {
      return 'salary';
    }

    if (query.contains('reksadana') ||
        query.contains('saham') ||
        query.contains('crypto') ||
        query.contains('invest') ||
        query.contains('dividend')) {
      return 'investment';
    }

    return null;
  }

  /// Get suggested merchants by region and optional category
  List<MerchantModel> getSuggestedMerchants({
    String countryCode = 'ID',
    String? categoryId,
    String? query,
  }) {
    final countryKey = countryCode.toUpperCase() == 'ID' ? 'ID' : 'GLOBAL';
    var merchants = _regionalMerchants[countryKey] ?? _regionalMerchants['ID']!;

    if (categoryId != null && categoryId.isNotEmpty) {
      merchants = merchants.where((m) => m.categoryId == categoryId).toList();
    }

    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      merchants = merchants.where((m) => m.name.toLowerCase().contains(q)).toList();
    }

    return merchants;
  }

  /// Search remote duplicate candidates or fallback to regional catalogue
  Future<List<Map<String, dynamic>>> searchMerchants(String query, {String countryCode = 'ID'}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    try {
      final remote = await _effectiveApi.searchMerchantDuplicates(trimmed);
      if (remote.isNotEmpty) return remote;
    } catch (_) {}

    // Fallback to local regional catalogue
    final localMatches = getSuggestedMerchants(countryCode: countryCode, query: trimmed);
    return localMatches.map((m) => {
      'id': m.id,
      'name': m.name,
      'categoryId': m.categoryId,
      'countryCode': m.countryCode,
      'isVerified': m.isVerified,
    }).toList();
  }

  /// Cleans ugly bank statement text using regex normalizer
  String normalizeMerchantText(String rawText) {
    return SmartMerchantNormalizer.clean(rawText);
  }

  /// Returns structured normalization result
  MerchantNormalizationResult analyzeMerchantText(String rawText) {
    return SmartMerchantNormalizer.normalize(rawText);
  }
}
