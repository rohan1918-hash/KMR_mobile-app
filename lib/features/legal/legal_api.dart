import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

/// Which app is asking — the server lists the documents relevant to it.
const kLegalApp = 'customer';

class LegalSummary {
  final String slug;
  final String title;
  final String summary;
  const LegalSummary(this.slug, this.title, this.summary);
}

class LegalBlock {
  final String type; // h2 | h3 | p | ul | ol | table
  final String? text;
  final List<String> items;
  final List<List<String>> rows;
  const LegalBlock(this.type, this.text, this.items, this.rows);

  factory LegalBlock.fromJson(Map<String, dynamic> j) => LegalBlock(
        j['type'] as String,
        j['text'] as String?,
        (j['items'] as List? ?? []).map((e) => e.toString()).toList(),
        (j['rows'] as List? ?? []).map((r) => (r as List).map((c) => c.toString()).toList()).toList(),
      );
}

class LegalDocument {
  final String slug;
  final String title;
  final String effectiveDate;
  final String version;
  final List<LegalBlock> blocks;
  const LegalDocument(this.slug, this.title, this.effectiveDate, this.version, this.blocks);
}

/// Company, support and grievance-officer details shown in Help & About.
class CompanyInfo {
  final Map<String, dynamic> raw;
  const CompanyInfo(this.raw);

  String get brandName => _s('brandName', 'Valley Rush');
  String get legalName => _s('legalName');
  String get cin => _s('cin');
  String get gstin => _s('gstin');
  String get address => _s('registeredAddress');
  String get supportEmail => _s('supportEmail');
  String get supportPhone => _s('supportPhone');
  String get supportWhatsapp => _s('supportWhatsapp');
  String get supportHours => _s('supportHours');
  Map<String, dynamic> get grievance => (raw['grievanceOfficer'] as Map?)?.cast<String, dynamic>() ?? {};

  String _s(String k, [String fallback = '']) {
    final v = raw[k];
    return v == null || v.toString().isEmpty ? fallback : v.toString();
  }
}

final legalListProvider = FutureProvider<List<LegalSummary>>((ref) async {
  final res = await ApiClient.dio.get('/api/public/legal', queryParameters: {'app': kLegalApp});
  return (res.data as List)
      .map((e) => LegalSummary(e['slug'] as String, e['title'] as String, (e['summary'] ?? '') as String))
      .toList();
});

final legalDocProvider = FutureProvider.family<LegalDocument, String>((ref, slug) async {
  final res = await ApiClient.dio.get('/api/public/legal/$slug');
  final j = res.data as Map<String, dynamic>;
  return LegalDocument(
    j['slug'] as String,
    j['title'] as String,
    (j['effectiveDate'] ?? '') as String,
    (j['version'] ?? '') as String,
    (j['blocks'] as List).map((b) => LegalBlock.fromJson(b as Map<String, dynamic>)).toList(),
  );
});

final companyProvider = FutureProvider<CompanyInfo>((ref) async {
  final res = await ApiClient.dio.get('/api/public/company');
  return CompanyInfo(res.data as Map<String, dynamic>);
});
