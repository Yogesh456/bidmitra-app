import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

// BidMitra ka apna server (WebDedis VPS) — app yahi se live tender padhta hai.
// HTTPS domain (DuckDNS) — app.bidmitra.in bhi yahi backend deta hai.
const String kApiBase = 'https://app.bidmitra.in/api/app';

/// Login token — session.dart ise bharta hai. Isi se server paid upyogkarta ko
/// pehchankar poori tender-details deta hai; bina token = guest (band details).
String? apiAuthToken;

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

Map<String, dynamic> _decode(http.Response res) {
  final body =
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  if (res.statusCode != 200 || body['ok'] != true) {
    throw ApiException(
        (body['error'] ?? 'Server jawab nahi de raha (${res.statusCode})')
            .toString());
  }
  return body;
}

Future<Map<String, dynamic>> _getJson(String path, {String? token}) async {
  final uri = Uri.parse('$kApiBase$path');
  final t = token ?? apiAuthToken;
  final res = await http.get(uri, headers: {
    if (t != null) 'Authorization': 'Bearer $t',
  }).timeout(const Duration(seconds: 25));
  return _decode(res);
}

Future<Map<String, dynamic>> _postJson(String path, Map<String, dynamic> data,
    {String? token}) async {
  final uri = Uri.parse('$kApiBase$path');
  final t = token ?? apiAuthToken;
  final res = await http
      .post(uri,
          headers: {
            'Content-Type': 'application/json',
            if (t != null) 'Authorization': 'Bearer $t',
          },
          body: jsonEncode(data))
      .timeout(const Duration(seconds: 30));
  return _decode(res);
}

Future<AppStats> fetchStats() async =>
    AppStats.fromJson(await _getJson('/stats'));

Future<AppMeta> fetchMeta() async => AppMeta.fromJson(await _getJson('/meta'));

class TenderPage {
  final int total;
  final List<Tender> tenders;

  /// Personal feed lagu hua ya nahi (profile ki category mili ho tabhi true)
  final bool personalApplied;
  TenderPage(this.total, this.tenders, {this.personalApplied = false});
}

Future<TenderPage> fetchTenders({
  String? state,
  String? district,
  String? sector,
  String? q,
  String sort = 'new',
  int page = 1,
  int limit = 20,
  bool personal = false,
}) async {
  final params = <String, String>{'sort': sort, 'page': '$page', 'limit': '$limit'};
  if (state != null && state.isNotEmpty) params['state'] = state;
  if (district != null && district.isNotEmpty) params['district'] = district;
  if (sector != null && sector.isNotEmpty) params['sector'] = sector;
  if (q != null && q.trim().isNotEmpty) params['q'] = q.trim();
  if (personal) params['feed'] = 'personal';
  final qs = Uri(queryParameters: params).query;
  final body = await _getJson('/tenders?$qs');
  final list = ((body['tenders'] as List?) ?? [])
      .map((e) => Tender.fromJson(e as Map<String, dynamic>))
      .toList();
  final personalApplied =
      (body['personal'] as Map<String, dynamic>?)?['applied'] == true;
  return TenderPage((body['total'] as num? ?? list.length).toInt(), list,
      personalApplied: personalApplied);
}

Future<Tender> fetchTender(String id) async {
  final body = await _getJson('/tenders/${Uri.encodeComponent(id)}');
  return Tender.fromJson(body['tender'] as Map<String, dynamic>);
}

// ---------------- OTP Login ----------------

Future<void> sendOtp(String number) async {
  await _postJson('/auth/send', {'number': number});
}

/// Sahi code par {token, user} lautata hai.
Future<({String token, AppUser user})> verifyOtp(
    String number, String code) async {
  final body = await _postJson('/auth/verify', {'number': number, 'code': code});
  return (
    token: body['token'].toString(),
    user: AppUser.fromJson(body['user'] as Map<String, dynamic>)
  );
}

Future<AppUser> fetchMe(String token) async {
  final body = await _getJson('/me', token: token);
  return AppUser.fromJson(body['user'] as Map<String, dynamic>);
}

Future<AppUser> saveProfile(String token, Map<String, dynamic> fields) async {
  final body = await _postJson('/me/profile', fields, token: token);
  return AppUser.fromJson(body['user'] as Map<String, dynamic>);
}

Future<void> postAppRequest(String? token,
    {required String type, required String item, String note = ''}) async {
  await _postJson('/requests', {'type': type, 'item': item, 'note': note},
      token: token);
}

Future<void> apiLogout(String token) async {
  try {
    await _postJson('/auth/logout', {}, token: token);
  } catch (_) {
    // Logout local par hi pakka hai — server jawab na de to bhi aage badho
  }
}
