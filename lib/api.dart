import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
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
  final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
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

  /// Location pasand (rajya/jila/city) lagu hui ya nahi
  final bool locApplied;
  TenderPage(this.total, this.tenders,
      {this.personalApplied = false, this.locApplied = false});
}

Future<TenderPage> fetchTenders({
  String? state,
  String? district,
  String? sector,
  String? source,
  String? type,
  String? q,
  String sort = 'new',
  int page = 1,
  int limit = 20,
  bool personal = false,
  int minValue = 0,
  int maxValue = 0,
}) async {
  final params = <String, String>{
    'sort': sort,
    'page': '$page',
    'limit': '$limit'
  };
  if (state != null && state.isNotEmpty) params['state'] = state;
  if (district != null && district.isNotEmpty) params['district'] = district;
  if (sector != null && sector.isNotEmpty) params['sector'] = sector;
  if (source != null && source.isNotEmpty) params['source'] = source;
  if (type != null && type.isNotEmpty) params['type'] = type;
  if (q != null && q.trim().isNotEmpty) params['q'] = q.trim();
  if (personal) params['feed'] = 'personal';
  if (minValue > 0) params['minValue'] = '$minValue';
  if (maxValue > 0) params['maxValue'] = '$maxValue';
  final qs = Uri(queryParameters: params).query;
  final body = await _getJson('/tenders?$qs');
  final list = ((body['tenders'] as List?) ?? [])
      .map((e) => Tender.fromJson(e as Map<String, dynamic>))
      .toList();
  final personalInfo = body['personal'] as Map<String, dynamic>?;
  return TenderPage((body['total'] as num? ?? list.length).toInt(), list,
      personalApplied: personalInfo?['applied'] == true,
      locApplied: personalInfo?['locApplied'] == true);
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
  final body =
      await _postJson('/auth/verify', {'number': number, 'code': code});
  return (
    token: body['token'].toString(),
    user: AppUser.fromJson(body['user'] as Map<String, dynamic>)
  );
}

/// Mobile number + password se login (password pehle OTP login ke baad
/// banana anivarya hai — niyam: 8+ akshar, 1 bada akshar, 1 number).
Future<({String token, AppUser user})> loginWithPassword(
    String number, String password) async {
  final body = await _postJson(
      '/auth/login-password', {'number': number, 'password': password});
  return (
    token: body['token'].toString(),
    user: AppUser.fromJson(body['user'] as Map<String, dynamic>)
  );
}

/// Password banana ya badalna. Badlav ke samay purana password bhi chahiye.
Future<AppUser> setAppPassword(String token, String password,
    {String? oldPassword}) async {
  final body = await _postJson(
      '/auth/set-password',
      {
        'password': password,
        if (oldPassword != null) 'oldPassword': oldPassword,
      },
      token: token);
  return AppUser.fromJson(body['user'] as Map<String, dynamic>);
}

Future<AppUser> fetchMe(String token) async {
  final body = await _getJson('/me', token: token);
  return AppUser.fromJson(body['user'] as Map<String, dynamic>);
}

Future<AppUser> saveProfile(String token, Map<String, dynamic> fields) async {
  final body = await _postJson('/me/profile', fields, token: token);
  return AppUser.fromJson(body['user'] as Map<String, dynamic>);
}

/// Location pasand (rajya/jila/city) + category save — sirf yahi do cheezein badalti hain
Future<AppUser> saveLocPrefs(
    String token, LocPrefs prefs, List<String> sectors) async {
  final body = await _postJson(
      '/me/loc-prefs', {'locPrefs': prefs.toJson(), 'sectors': sectors},
      token: token);
  return AppUser.fromJson(body['user'] as Map<String, dynamic>);
}

/// Server se aaya hua aadha path (jaise cropUrl) pura URL banao —
/// path me /api/app pehle se ho to base dobara nahi jodna (v1.11.1 ki photo-wali galti)
String mediaUrl(String path) {
  if (path.startsWith('http')) return path;
  if (path.startsWith('/api/app/')) return 'https://app.bidmitra.in$path';
  return '$kApiBase$path';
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

// ---------- Meri Requests ----------
class MyRequest {
  final String id;
  final String type;
  final String item;
  final String note;
  final DateTime? at;
  final String status;
  MyRequest(
      {required this.id,
      required this.type,
      required this.item,
      required this.note,
      required this.at,
      required this.status});
  factory MyRequest.fromJson(Map<String, dynamic> j) => MyRequest(
        id: (j['id'] ?? '').toString(),
        type: (j['type'] ?? '').toString(),
        item: (j['item'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
        at: DateTime.tryParse((j['at'] ?? '').toString()),
        status: (j['status'] ?? 'Nayi').toString(),
      );
}

Future<List<MyRequest>> fetchMyRequests() async {
  final body = await _getJson('/requests');
  return ((body['requests'] as List?) ?? [])
      .map((e) => MyRequest.fromJson(e as Map<String, dynamic>))
      .toList();
}

// ---------- Expert Chat ----------
class ChatMsg {
  final String from;
  final String text;
  final DateTime? at;
  ChatMsg({required this.from, required this.text, required this.at});
  bool get isAdmin => from == 'admin';
  factory ChatMsg.fromJson(Map<String, dynamic> j) => ChatMsg(
        from: (j['from'] ?? 'user').toString(),
        text: (j['text'] ?? '').toString(),
        at: DateTime.tryParse((j['at'] ?? '').toString()),
      );
}

Future<List<ChatMsg>> fetchChat() async {
  final body = await _getJson('/chat');
  return ((body['messages'] as List?) ?? [])
      .map((e) => ChatMsg.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<void> sendChat(String text) async {
  await _postJson('/chat', {'text': text});
}

// ---------- Document Vault (server files) ----------
class VaultFile {
  final String id;
  final String name;
  final int size;
  final DateTime? at;
  VaultFile(
      {required this.id,
      required this.name,
      required this.size,
      required this.at});
  factory VaultFile.fromJson(Map<String, dynamic> j) => VaultFile(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        size: (j['size'] as num? ?? 0).toInt(),
        at: DateTime.tryParse((j['at'] ?? '').toString()),
      );
}

Future<List<VaultFile>> fetchVaultFiles() async {
  final body = await _getJson('/vault');
  return ((body['files'] as List?) ?? [])
      .map((e) => VaultFile.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<void> uploadVaultFile(String name, List<int> bytes) async {
  await _postJson(
      '/vault/upload', {'name': name, 'dataBase64': base64Encode(bytes)});
}

Future<void> deleteVaultFile(String id) async {
  final uri = Uri.parse('$kApiBase/vault/$id');
  final res = await http.delete(uri, headers: {
    if (apiAuthToken != null) 'Authorization': 'Bearer $apiAuthToken',
  }).timeout(const Duration(seconds: 30));
  _decode(res);
}

Future<String> vaultDownloadLink(String id) async {
  final body = await _getJson('/vault/link/$id');
  return (body['url'] ?? '').toString();
}

// ---------- Market Jaankari ----------
Future<Map<String, dynamic>> fetchInsights() async {
  return _getJson('/insights');
}

// ---------- AI Tender Assistant ----------
Future<String> aiExplain(String tenderId) async {
  final body = await _postJson('/ai/explain', {'tenderId': tenderId});
  return (body['text'] ?? '').toString();
}

// ---------- Notifications (server) ----------
class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? tenderId;
  final DateTime? at;
  final bool read;
  AppNotification(
      {required this.id,
      required this.type,
      required this.title,
      required this.body,
      required this.tenderId,
      required this.at,
      required this.read});
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: (j['id'] ?? '').toString(),
        type: (j['type'] ?? 'system').toString(),
        title: (j['title'] ?? '').toString(),
        body: (j['body'] ?? '').toString(),
        tenderId: (j['tenderId'] ?? '').toString().isEmpty
            ? null
            : (j['tenderId']).toString(),
        at: DateTime.tryParse((j['at'] ?? '').toString()),
        read: j['read'] == true,
      );
}

Future<({List<AppNotification> items, int unread})> fetchNotifications() async {
  final body = await _getJson('/notifications');
  final items = ((body['notifications'] as List?) ?? [])
      .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
      .toList();
  return (items: items, unread: (body['unread'] as num? ?? 0).toInt());
}

Future<void> markNotificationsRead({String? id}) async {
  await _postJson('/notifications/read', {if (id != null) 'id': id});
}

/// FCM token server par darj karo — push suchnaein isi token par aati hain.
Future<void> registerFcmToken(String token) async {
  await _postJson('/fcm/token', {'token': token});
}

// ---------- Admin (gupt login — Profile me version par 7 baar tap) ----------
// Admin token user token se bilkul alag hai; sirf is device par rehta hai.
String? adminToken;

Future<void> adminLoadSaved() async {
  final prefs = await SharedPreferences.getInstance();
  adminToken = prefs.getString('admin_token');
}

Future<void> adminLogin(String password) async {
  final body = await _postJson('/admin/login', {'password': password});
  adminToken = (body['adminToken'] ?? '').toString();
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('admin_token', adminToken!);
}

Future<void> adminLogoutSaved() async {
  adminToken = null;
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('admin_token');
}

Future<Map<String, dynamic>> _adminGet(String path) async {
  final res = await http.get(Uri.parse('$kApiBase$path'), headers: {
    if (adminToken != null) 'X-Admin-Token': adminToken!,
  }).timeout(const Duration(seconds: 25));
  return _decode(res);
}

Future<Map<String, dynamic>> _adminPost(
    String path, Map<String, dynamic> data) async {
  final res = await http
      .post(Uri.parse('$kApiBase$path'),
          headers: {
            'Content-Type': 'application/json',
            if (adminToken != null) 'X-Admin-Token': adminToken!,
          },
          body: jsonEncode(data))
      .timeout(const Duration(seconds: 30));
  return _decode(res);
}

List<Map<String, dynamic>> _mapList(dynamic v) => ((v as List?) ?? [])
    .map((e) => (e as Map).cast<String, dynamic>())
    .toList();

Future<Map<String, dynamic>> fetchAdminStats() async =>
    (await _adminGet('/admin/stats'))['stats'] as Map<String, dynamic>;

Future<List<Map<String, dynamic>>> fetchAdminUsers(String q) async =>
    _mapList((await _adminGet(
            '/admin/users${q.trim().isEmpty ? '' : '?q=${Uri.encodeComponent(q.trim())}'}'))
        ['users']);

Future<void> adminSetPlan(String number, String plan) async =>
    await _adminPost('/admin/plan', {'number': number, 'plan': plan});

Future<void> adminPwReset(String number) async =>
    await _adminPost('/admin/pw-reset', {'number': number});

Future<List<Map<String, dynamic>>> fetchAdminRequests(String status) async =>
    _mapList((await _adminGet(
            '/admin/requests${status.isEmpty ? '' : '?status=${Uri.encodeComponent(status)}'}'))
        ['requests']);

Future<void> adminSetRequestStatus(String id, String status) async =>
    await _adminPost('/admin/request-status', {'id': id, 'status': status});

Future<List<Map<String, dynamic>>> fetchAdminChats() async =>
    _mapList((await _adminGet('/admin/chats'))['chats']);

Future<List<ChatMsg>> fetchAdminChat(String number) async =>
    ((await _adminGet('/admin/chat?number=$number'))['messages'] as List? ??
            [])
        .map((e) => ChatMsg.fromJson(e as Map<String, dynamic>))
        .toList();

Future<void> adminChatReply(String number, String text) async =>
    await _adminPost('/admin/chat-reply', {'number': number, 'text': text});

Future<List<Map<String, dynamic>>> fetchAdminVault() async =>
    _mapList((await _adminGet('/admin/vault'))['vault']);

Future<List<Map<String, dynamic>>> fetchAdminManualTenders() async =>
    _mapList((await _adminGet('/admin/manual-tenders'))['tenders']);

Future<void> adminTenderAdd(Map<String, dynamic> fields) async =>
    await _adminPost('/admin/tender-add', fields);

Future<void> adminTenderDelete(String id) async =>
    await _adminPost('/admin/tender-delete', {'id': id});

Future<Map<String, dynamic>> fetchAdminPortals() async =>
    _adminGet('/admin/portals');

Future<Map<String, dynamic>> fetchAdminEpaper() async =>
    _adminGet('/admin/epaper');

Future<void> adminEpaperApprove(String id,
        [Map<String, dynamic>? fields]) async =>
    await _adminPost('/admin/epaper-approve', {'id': id, ...?fields});

Future<void> adminEpaperReject(String id) async =>
    await _adminPost('/admin/epaper-reject', {'id': id});
