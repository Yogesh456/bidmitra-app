import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

// BidMitra ka apna server (WebDedis VPS) — app yahi se live tender padhta hai.
const String kApiBase = 'http://103.190.243.41:8025/api/app';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

Future<Map<String, dynamic>> _getJson(String path) async {
  final uri = Uri.parse('$kApiBase$path');
  final res = await http.get(uri).timeout(const Duration(seconds: 25));
  if (res.statusCode != 200) {
    throw ApiException('Server jawab nahi de raha (${res.statusCode})');
  }
  final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  if (body['ok'] != true) {
    throw ApiException((body['error'] ?? 'Kuch gadbad ho gayi').toString());
  }
  return body;
}

Future<AppStats> fetchStats() async =>
    AppStats.fromJson(await _getJson('/stats'));

Future<AppMeta> fetchMeta() async => AppMeta.fromJson(await _getJson('/meta'));

class TenderPage {
  final int total;
  final List<Tender> tenders;
  TenderPage(this.total, this.tenders);
}

Future<TenderPage> fetchTenders({
  String? state,
  String? district,
  String? sector,
  String? q,
  String sort = 'new',
  int page = 1,
  int limit = 20,
}) async {
  final params = <String, String>{'sort': sort, 'page': '$page', 'limit': '$limit'};
  if (state != null && state.isNotEmpty) params['state'] = state;
  if (district != null && district.isNotEmpty) params['district'] = district;
  if (sector != null && sector.isNotEmpty) params['sector'] = sector;
  if (q != null && q.trim().isNotEmpty) params['q'] = q.trim();
  final qs = Uri(queryParameters: params).query;
  final body = await _getJson('/tenders?$qs');
  final list = ((body['tenders'] as List?) ?? [])
      .map((e) => Tender.fromJson(e as Map<String, dynamic>))
      .toList();
  return TenderPage((body['total'] as num? ?? list.length).toInt(), list);
}

Future<Tender> fetchTender(String id) async {
  final body = await _getJson('/tenders/${Uri.encodeComponent(id)}');
  return Tender.fromJson(body['tender'] as Map<String, dynamic>);
}
