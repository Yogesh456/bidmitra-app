import 'dart:async';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../models.dart';
import '../utils.dart';
import 'notifications.dart';

// ---------------- Gupt Admin Pravesh ----------------
// Profile me "App version" par 7 baar tap karne se hi Admin Login khulta hai —
// aam user ko ye kahin dikhai nahi deta. Password wahi hai jo web dashboard
// (bidmitra.in/app-admin) ka hai.

class SecretVersionText extends StatefulWidget {
  const SecretVersionText({super.key});
  @override
  State<SecretVersionText> createState() => _SecretVersionTextState();
}

class _SecretVersionTextState extends State<SecretVersionText> {
  int _taps = 0;
  Timer? _timer;

  void _onTap() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () => _taps = 0);
    _taps++;
    if (_taps >= 7) {
      _taps = 0;
      AdminGate.open(context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      behavior: HitTestBehavior.opaque,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 6),
        child: Text('App version 1.12.1',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(Brand.muted))),
      ),
    );
  }
}

class AdminGate {
  static Future<void> open(BuildContext context) async {
    await adminLoadSaved();
    if (adminToken != null) {
      try {
        await fetchAdminStats();
        if (!context.mounted) return;
        _pushHome(context);
        return;
      } catch (_) {
        await adminLogoutSaved();
      }
    }
    if (!context.mounted) return;
    _showLogin(context);
  }

  static void _pushHome(BuildContext context) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const AdminHomeScreen()));
  }

  static void _showLogin(BuildContext context) {
    final ctrl = TextEditingController();
    String? error;
    bool busy = false;
    showDialog(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx, setD) => AlertDialog(
          title: const Row(children: [
            Icon(PhosphorIconsRegular.lockKey,
                size: 20, color: Color(Brand.navy)),
            SizedBox(width: 8),
            Text('Admin Login', style: TextStyle(fontSize: 17)),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                  'Ye sirf admin ke liye hai. Wahi password daliye jo web dashboard (bidmitra.in/app-admin) ka hai.',
                  style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: Color(Brand.secondary))),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Admin Password',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (_) async {
                  if (busy) return;
                  setD(() {
                    busy = true;
                    error = null;
                  });
                  try {
                    await adminLogin(ctrl.text);
                    if (dctx.mounted) Navigator.pop(dctx);
                    if (context.mounted) _pushHome(context);
                  } catch (e) {
                    setD(() {
                      busy = false;
                      error = e.toString();
                    });
                  }
                },
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!,
                    style: const TextStyle(
                        fontSize: 13, color: Color(Brand.danger))),
              ],
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dctx),
                child: const Text('Band Kijiye')),
            ElevatedButton(
              onPressed: busy
                  ? null
                  : () async {
                      setD(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        await adminLogin(ctrl.text);
                        if (dctx.mounted) Navigator.pop(dctx);
                        if (context.mounted) _pushHome(context);
                      } catch (e) {
                        setD(() {
                          busy = false;
                          error = e.toString();
                        });
                      }
                    },
              child: Text(busy ? 'Rukiye…' : 'Login'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Saajha helpers ----------------

Widget _adminCard(List<Widget> children) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(Brand.cardRadius),
      border: Border.all(color: const Color(Brand.border)),
    ),
    child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );
}

Widget _badge(String text, int color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Color(color).withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text,
        style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w700, color: Color(color))),
  );
}

Future<void> _openUrl(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  final ok =
      await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link nahi khula.')));
  }
}

void _snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));
}

String _planLabel(String p) =>
    p == 'pro' ? 'Pro' : p == 'business' ? 'Business' : 'Free';

// ---------------- Admin Home ----------------

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});
  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  Map<String, dynamic>? _stats;
  String? _error;
  int _epaperPending = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await fetchAdminStats();
      if (mounted) {
        setState(() {
          _stats = s;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
    try {
      final ep = await fetchAdminEpaper();
      if (mounted) {
        setState(() => _epaperPending = (ep['pending'] as num?)?.toInt() ?? 0);
      }
    } catch (_) {}
  }

  Widget _statBox(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Brand.cardRadius),
          border: Border.all(color: const Color(Brand.border)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 19, color: const Color(Brand.royal)),
          const SizedBox(height: 7),
          Text(value,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: Color(Brand.muted))),
        ]),
      ),
    );
  }

  Widget _tile(IconData icon, String title, String sub, Widget screen,
      {String? badge}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        border: Border.all(color: const Color(Brand.border)),
      ),
      child: ListTile(
        leading: Icon(icon, size: 22, color: const Color(Brand.royal)),
        title: Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(Brand.navy))),
        subtitle: Text(sub,
            style: const TextStyle(
                fontSize: 12, color: Color(Brand.muted))),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (badge != null) _badge(badge, Brand.danger),
          const SizedBox(width: 4),
          const Icon(PhosphorIconsRegular.caretRight,
              size: 17, color: Color(Brand.muted)),
        ]),
        onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => screen))
            .then((_) => _load()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          IconButton(
            icon: const Icon(PhosphorIconsRegular.signOut),
            tooltip: 'Admin Logout',
            onPressed: () async {
              await adminLogoutSaved();
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null)
              _adminCard([
                Text('Stats nahi aaye: $_error',
                    style: const TextStyle(
                        fontSize: 13, color: Color(Brand.danger))),
              ]),
            if (s != null) ...[
              Row(children: [
                _statBox('Kul Users', fmtCount((s['users'] as num).toInt()),
                    PhosphorIconsRegular.users),
                const SizedBox(width: 10),
                _statBox('Paid Users',
                    fmtCount((s['paid'] as num).toInt()),
                    PhosphorIconsRegular.crown),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                _statBox('Live Tender',
                    fmtCount((s['liveTenders'] as num).toInt()),
                    PhosphorIconsRegular.briefcase),
                const SizedBox(width: 10),
                _statBox('Aaj Naye Tender',
                    fmtCount((s['todayNew'] as num).toInt()),
                    PhosphorIconsRegular.sparkle),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                _statBox('Vault Files',
                    fmtCount((s['vaultFiles'] as num).toInt()),
                    PhosphorIconsRegular.folderOpen),
                const SizedBox(width: 10),
                _statBox('Naye Users (7 din)',
                    fmtCount((s['newUsers7'] as num).toInt()),
                    PhosphorIconsRegular.chartLine),
              ]),
              const SizedBox(height: 16),
            ],
            _tile(PhosphorIconsRegular.users, 'Users',
                'Plan badliye, password reset kijiye',
                const AdminUsersScreen()),
            _tile(
                PhosphorIconsRegular.clipboardText,
                'Requests',
                'Plan aur support request ka status badliye',
                const AdminRequestsScreen(),
                badge: s != null && (s['pendingRequests'] as num).toInt() > 0
                    ? '${(s['pendingRequests'] as num).toInt()} nayi'
                    : null),
            _tile(
                PhosphorIconsRegular.chatCircleText,
                'Expert Chat',
                'Users ke sawalon ke jawab dijiye',
                const AdminChatsScreen(),
                badge: s != null && (s['unansweredChats'] as num).toInt() > 0
                    ? '${(s['unansweredChats'] as num).toInt()} baaki'
                    : null),
            _tile(PhosphorIconsRegular.plusCircle, 'Manual Tender',
                'Akhbaar/portal se mila tender jodiye',
                const AdminTenderScreen()),
            _tile(
                PhosphorIconsRegular.newspaper,
                'E-Paper Review',
                'Akhbaar se aaye tender — photo jaanch kar approve kijiye',
                const AdminEpaperScreen(),
                badge: _epaperPending > 0 ? '$_epaperPending naye' : null),
            _tile(
                PhosphorIconsRegular.bellRinging,
                'Admin Suchnayein',
                'E-Paper aur manual-check ki suchnaein (user suchi se alag)',
                NotificationsScreen(adminOnly: true, onOpenTender: (_) {})),
            _tile(PhosphorIconsRegular.globe, 'Portal Directory',
                'Manual check soochi, 55 portal aur 14 akhbaar',
                const AdminDirectoryScreen()),
            _tile(PhosphorIconsRegular.folderOpen, 'Document Vault',
                'Kis user ke paas kitni files hain',
                const AdminVaultScreen()),
          ],
        ),
      ),
    );
  }
}

// ---------------- Admin: Users ----------------

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  Future<void> _load(String q) async {
    setState(() => _loading = true);
    try {
      final u = await fetchAdminUsers(q);
      if (mounted) {
        setState(() {
          _users = u;
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  void _userActions(Map<String, dynamic> u) {
    final number = (u['number'] ?? '').toString();
    showModalBottomSheet(
      context: context,
      builder: (bctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text((u['name'] ?? '').toString().isEmpty
                ? number
                : '${u['name']} • $number'),
            subtitle: Text(
                'Abhi ka plan: ${_planLabel((u['plan'] ?? 'free').toString())}'),
          ),
          const Divider(height: 1),
          for (final p in ['free', 'pro', 'business'])
            ListTile(
              leading: const Icon(PhosphorIconsRegular.crown, size: 20),
              title: Text('Plan: ${_planLabel(p)}'),
              onTap: () async {
                Navigator.pop(bctx);
                try {
                  await adminSetPlan(number, p);
                  if (mounted) {
                    _snack(context, '$number ka plan ${_planLabel(p)} ho gaya.');
                    _load('');
                  }
                } catch (e) {
                  if (mounted) _snack(context, e.toString());
                }
              },
            ),
          ListTile(
            leading: const Icon(PhosphorIconsRegular.lockKey, size: 20),
            title: const Text('Password Reset'),
            subtitle: const Text(
                'User OTP se login karke naya password banayega'),
            onTap: () async {
              Navigator.pop(bctx);
              try {
                await adminPwReset(number);
                if (mounted) _snack(context, '$number ka password reset ho gaya.');
              } catch (e) {
                if (mounted) _snack(context, e.toString());
              }
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: const Text('Users')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Number, naam ya firm se khojiye',
              prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass, size: 19),
              border: OutlineInputBorder(),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (v) {
              _debounce?.cancel();
              _debounce =
                  Timer(const Duration(milliseconds: 450), () => _load(v));
            },
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Text(_error!,
                          style: const TextStyle(color: Color(Brand.danger))))
                  : _users.isEmpty
                      ? const Center(child: Text('Koi user nahi mila.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _users.length,
                          itemBuilder: (context, i) {
                            final u = _users[i];
                            final name = (u['name'] ?? '').toString();
                            final firm = (u['firmName'] ?? '').toString();
                            final place = [
                              (u['city'] ?? '').toString(),
                              (u['state'] ?? '').toString()
                            ].where((x) => x.isNotEmpty).join(', ');
                            return _adminCard([
                              Row(children: [
                                Expanded(
                                  child: Text(
                                      name.isEmpty ? (u['number']).toString() : name,
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Color(Brand.navy))),
                                ),
                                _badge(
                                    _planLabel((u['plan'] ?? 'free').toString()),
                                    (u['plan'] ?? 'free') == 'free'
                                        ? Brand.muted
                                        : Brand.royal),
                              ]),
                              const SizedBox(height: 3),
                              Text(
                                  '${u['number']}${firm.isNotEmpty ? ' • $firm' : ''}${place.isNotEmpty ? ' • $place' : ''}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(Brand.secondary))),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: OutlinedButton(
                                  onPressed: () => _userActions(u),
                                  child: const Text('Plan / Password'),
                                ),
                              ),
                            ]);
                          },
                        ),
        ),
      ]),
    );
  }
}

// ---------------- Admin: Requests ----------------

class AdminRequestsScreen extends StatefulWidget {
  const AdminRequestsScreen({super.key});
  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> {
  static const _filters = ['', 'Nayi', 'Chal Rahi Hai', 'Poori', 'Band'];
  static const _filterLabels = ['Saari', 'Nayi', 'Chal Rahi Hai', 'Poori', 'Band'];
  String _filter = '';
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await fetchAdminRequests(_filter);
      if (mounted) {
        setState(() {
          _items = r;
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _changeStatus(Map<String, dynamic> r) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (bctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(title: Text('Naya status chunein')),
          for (final st in ['Nayi', 'Chal Rahi Hai', 'Poori', 'Band'])
            ListTile(
              title: Text(st),
              onTap: () => Navigator.pop(bctx, st),
            ),
        ]),
      ),
    );
    if (picked == null || picked == (r['status'] ?? 'Nayi')) return;
    try {
      await adminSetRequestStatus((r['id'] ?? '').toString(), picked);
      if (mounted) {
        _snack(context, 'Status "$picked" ho gaya — user ko suchna chali gayi.');
        _load();
      }
    } catch (e) {
      if (mounted) _snack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: const Text('Requests')),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            itemCount: _filters.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(_filterLabels[i]),
                selected: _filter == _filters[i],
                onSelected: (_) {
                  setState(() => _filter = _filters[i]);
                  _load();
                },
              ),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Text(_error!,
                          style: const TextStyle(color: Color(Brand.danger))))
                  : _items.isEmpty
                      ? const Center(child: Text('Koi request nahi hai.'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: _items.length,
                          itemBuilder: (context, i) {
                            final r = _items[i];
                            final status = (r['status'] ?? 'Nayi').toString();
                            return _adminCard([
                              Row(children: [
                                Expanded(
                                  child: Text((r['item'] ?? 'Request').toString(),
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Color(Brand.navy))),
                                ),
                                _badge(
                                    status,
                                    status == 'Poori'
                                        ? Brand.teal
                                        : status == 'Nayi'
                                            ? Brand.danger
                                            : Brand.royal),
                              ]),
                              const SizedBox(height: 3),
                              Text(
                                  '${r['number']} • ${(r['type'] ?? '') == 'plan' ? 'Plan Request' : 'Support'} • ${fmtDate(DateTime.tryParse((r['ts'] ?? '').toString()))}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(Brand.secondary))),
                              if ((r['note'] ?? '').toString().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text((r['note']).toString(),
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(Brand.secondary))),
                              ],
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: OutlinedButton(
                                  onPressed: () => _changeStatus(r),
                                  child: const Text('Status Badliye'),
                                ),
                              ),
                            ]);
                          },
                        ),
        ),
      ]),
    );
  }
}

// ---------------- Admin: Expert Chat ----------------

class AdminChatsScreen extends StatefulWidget {
  const AdminChatsScreen({super.key});
  @override
  State<AdminChatsScreen> createState() => _AdminChatsScreenState();
}

class _AdminChatsScreenState extends State<AdminChatsScreen> {
  List<Map<String, dynamic>> _chats = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final c = await fetchAdminChats();
      if (mounted) {
        setState(() {
          _chats = c;
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: const Text('Expert Chat')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Text(_error!,
                      style: const TextStyle(color: Color(Brand.danger))))
              : _chats.isEmpty
                  ? const Center(child: Text('Abhi koi baatcheet nahi hai.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _chats.length,
                      itemBuilder: (context, i) {
                        final c = _chats[i];
                        final waiting = c['waiting'] == true;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(Brand.cardRadius),
                            border:
                                Border.all(color: const Color(Brand.border)),
                          ),
                          child: ListTile(
                            leading: const Icon(
                                PhosphorIconsRegular.chatCircleText,
                                color: Color(Brand.royal)),
                            title: Text((c['number'] ?? '').toString(),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(Brand.navy))),
                            subtitle: Text((c['lastText'] ?? '').toString(),
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            trailing: waiting
                                ? _badge('Jawab baaki', Brand.danger)
                                : null,
                            onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => AdminChatThreadScreen(
                                            number:
                                                (c['number']).toString())))
                                .then((_) => _load()),
                          ),
                        );
                      },
                    ),
    );
  }
}

class AdminChatThreadScreen extends StatefulWidget {
  final String number;
  const AdminChatThreadScreen({super.key, required this.number});
  @override
  State<AdminChatThreadScreen> createState() => _AdminChatThreadScreenState();
}

class _AdminChatThreadScreenState extends State<AdminChatThreadScreen> {
  List<ChatMsg> _msgs = [];
  bool _loading = true;
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final m = await fetchAdminChat(widget.number);
      if (mounted) {
        setState(() {
          _msgs = m;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    try {
      await adminChatReply(widget.number, text);
      _load();
    } catch (e) {
      if (mounted) _snack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: Text(widget.number)),
      body: Column(children: [
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _msgs.length,
                  itemBuilder: (context, i) {
                    final m = _msgs[i];
                    final mine = m.isAdmin;
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * 0.78),
                        decoration: BoxDecoration(
                          color: mine
                              ? const Color(Brand.royal)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: mine
                              ? null
                              : Border.all(
                                  color: const Color(Brand.border)),
                        ),
                        child: Text(m.text,
                            style: TextStyle(
                                fontSize: 14,
                                height: 1.4,
                                color: mine
                                    ? Colors.white
                                    : const Color(Brand.navy))),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  decoration: const InputDecoration(
                    hintText: 'Jawab likhiye…',
                    border: OutlineInputBorder(),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  maxLines: 3,
                  minLines: 1,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _send,
                icon: const Icon(PhosphorIconsRegular.paperPlaneTilt,
                    size: 19),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ---------------- Admin: Manual Tender ----------------

class AdminTenderScreen extends StatefulWidget {
  const AdminTenderScreen({super.key});
  @override
  State<AdminTenderScreen> createState() => _AdminTenderScreenState();
}

class _AdminTenderScreenState extends State<AdminTenderScreen> {
  final _title = TextEditingController();
  final _org = TextEditingController();
  final _refNo = TextEditingController();
  final _district = TextEditingController();
  final _location = TextEditingController();
  final _pincode = TextEditingController();
  final _value = TextEditingController();
  final _emd = TextEditingController();
  final _url = TextEditingController();
  AppMeta? _meta;
  String _sector = 'civil';
  String _state = 'Chhattisgarh';
  String _type = 'Works';
  DateTime? _closingDate;
  TimeOfDay? _closingTime;
  bool _saving = false;
  List<Map<String, dynamic>> _mine = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final m = await fetchMeta();
      if (mounted) setState(() => _meta = m);
    } catch (_) {}
    _loadMine();
  }

  Future<void> _loadMine() async {
    try {
      final t = await fetchAdminManualTenders();
      if (mounted) setState(() => _mine = t);
    } catch (_) {}
  }

  String _p2(int v) => v.toString().padLeft(2, '0');

  Future<void> _submit() async {
    if (_title.text.trim().length < 10) {
      _snack(context, 'Tender ka naam kam se kam 10 akshar ka daliye.');
      return;
    }
    if (_closingDate == null || _closingTime == null) {
      _snack(context, 'Aakhri taarikh aur samay chunein.');
      return;
    }
    final dt = DateTime(_closingDate!.year, _closingDate!.month,
        _closingDate!.day, _closingTime!.hour, _closingTime!.minute);
    if (dt.isBefore(DateTime.now())) {
      _snack(context, 'Aakhri taarikh aane wali honi chahiye.');
      return;
    }
    setState(() => _saving = true);
    try {
      await adminTenderAdd({
        'title': _title.text.trim(),
        'org': _org.text.trim(),
        'refNo': _refNo.text.trim(),
        'type': _type,
        'sector': _sector,
        'state': _state,
        'district': _district.text.trim(),
        'location': _location.text.trim(),
        'pincode': _pincode.text.trim(),
        'valueInr': _value.text.trim(),
        'emdInr': _emd.text.trim(),
        'portalUrl': _url.text.trim(),
        'closingAt':
            '${dt.year}-${_p2(dt.month)}-${_p2(dt.day)}T${_p2(dt.hour)}:${_p2(dt.minute)}',
      });
      if (mounted) {
        _snack(context, 'Manual tender jud gaya — app me live hai.');
        _title.clear();
        _org.clear();
        _refNo.clear();
        _loadMine();
      }
    } catch (e) {
      if (mounted) _snack(context, e.toString());
    }
    if (mounted) setState(() => _saving = false);
  }

  Widget _field(String label, TextEditingController c,
      {TextInputType? kb, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        keyboardType: kb,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sectors = _meta?.sectors ?? [];
    final states = _meta?.states.map((s) => s.name).toList() ?? [];
    if (sectors.isNotEmpty && !sectors.any((s) => s.key == _sector)) {
      _sector = sectors.first.key;
    }
    if (states.isNotEmpty && !states.contains(_state)) {
      _state = states.first;
    }
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: const Text('Manual Tender Jodiye')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _adminCard([
            const Text('Naya Manual Tender',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
            const SizedBox(height: 4),
            const Text(
                'Akhbaar ya manual portal par mila tender yahan jodiye — sirf LIVE tender judta hai.',
                style:
                    TextStyle(fontSize: 13, color: Color(Brand.secondary))),
            const SizedBox(height: 12),
            _field('Tender ka Naam *', _title),
            _field('Vibhaag / Sangathan', _org),
            _field('NIT / Tender No.', _refNo),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(
                      labelText: 'Kism',
                      border: OutlineInputBorder(),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white),
                  items: ['Works', 'Goods', 'Services']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setState(() => _type = v ?? 'Works'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: sectors.any((s) => s.key == _sector)
                      ? _sector
                      : (sectors.isNotEmpty ? sectors.first.key : 'civil'),
                  decoration: const InputDecoration(
                      labelText: 'Category *',
                      border: OutlineInputBorder(),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white),
                  items: sectors
                      .map((s) => DropdownMenuItem(
                          value: s.key,
                          child: Text(s.label,
                              overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) => setState(() => _sector = v ?? _sector),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: states.contains(_state)
                  ? _state
                  : (states.isNotEmpty ? states.first : 'Chhattisgarh'),
              decoration: const InputDecoration(
                  labelText: 'Rajya *',
                  border: OutlineInputBorder(),
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white),
              items: states
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => _state = v ?? _state),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _field('Zila', _district)),
              const SizedBox(width: 10),
              Expanded(child: _field('Sthan / Shahar', _location)),
            ]),
            Row(children: [
              Expanded(
                  child: _field('Anumaanit Raashi (₹)', _value,
                      kb: TextInputType.number)),
              const SizedBox(width: 10),
              Expanded(
                  child:
                      _field('EMD (₹)', _emd, kb: TextInputType.number)),
            ]),
            _field('Portal Link (ho to)', _url),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(PhosphorIconsRegular.calendarBlank,
                      size: 18),
                  label: Text(_closingDate == null
                      ? 'Aakhri Taarikh *'
                      : fmtDate(_closingDate)),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate:
                          DateTime.now().add(const Duration(days: 365)),
                      initialDate: _closingDate ??
                          DateTime.now().add(const Duration(days: 7)),
                    );
                    if (d != null) setState(() => _closingDate = d);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon:
                      const Icon(PhosphorIconsRegular.clock, size: 18),
                  label: Text(_closingTime == null
                      ? 'Samay *'
                      : _closingTime!.format(context)),
                  onPressed: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: _closingTime ??
                          const TimeOfDay(hour: 17, minute: 0),
                    );
                    if (t != null) setState(() => _closingTime = t);
                  },
                ),
              ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(Brand.royal),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: Text(_saving ? 'Jud raha hai…' : 'Tender Jodiye'),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          const Text('Mere Jode Hue Manual Tender',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
          const SizedBox(height: 8),
          if (_mine.isEmpty)
            const Text('Abhi koi manual tender nahi joda gaya.',
                style: TextStyle(fontSize: 13, color: Color(Brand.muted))),
          for (final t in _mine)
            _adminCard([
              Row(children: [
                Expanded(
                  child: Text((t['title'] ?? '').toString(),
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(Brand.navy))),
                ),
                IconButton(
                  icon: const Icon(PhosphorIconsRegular.trash,
                      size: 19, color: Color(Brand.danger)),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (dctx) => AlertDialog(
                        title: const Text('Tender hatayein?'),
                        content: Text((t['title'] ?? '').toString()),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(dctx, false),
                              child: const Text('Nahi')),
                          TextButton(
                              onPressed: () => Navigator.pop(dctx, true),
                              child: const Text('Hatayein')),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await adminTenderDelete((t['id'] ?? '').toString());
                      _loadMine();
                    }
                  },
                ),
              ]),
              Text(
                  '${t['sectorLabel']} • ${t['state']} • Band: ${fmtDate(DateTime.tryParse((t['closingAt'] ?? '').toString()))}',
                  style: const TextStyle(
                      fontSize: 13, color: Color(Brand.secondary))),
            ]),
        ],
      ),
    );
  }
}

// ---------------- Admin: Portal Directory ----------------

class AdminDirectoryScreen extends StatefulWidget {
  const AdminDirectoryScreen({super.key});
  @override
  State<AdminDirectoryScreen> createState() => _AdminDirectoryScreenState();
}

class _AdminDirectoryScreenState extends State<AdminDirectoryScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  String _q = '';
  String _state = '';
  String _sector = '';
  bool _onlyManual = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await fetchAdminPortals();
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  bool _matches(Map<String, dynamic> p) {
    if (_onlyManual && p['manual'] != true) return false;
    if (_state.isNotEmpty && (p['state'] ?? '') != _state) return false;
    if (_sector.isNotEmpty &&
        !((p['sectorKeys'] as List?) ?? []).contains(_sector)) {
      return false;
    }
    if (_q.isNotEmpty &&
        !'${p['name']} ${p['sub'] ?? ''}'
            .toLowerCase()
            .contains(_q.toLowerCase())) {
      return false;
    }
    return true;
  }

  Widget _portalCard(Map<String, dynamic> p, {bool checkList = false}) {
    final manual = p['manual'] == true;
    final fails = (p['fails'] as num? ?? 0).toInt();
    final failing = !manual && fails >= 2;
    final tops = ((p['topSectors'] as List?) ?? [])
        .map((e) => '${(e as Map)['label']} (${e['count']})')
        .join(' • ');
    return _adminCard([
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text((p['name'] ?? '').toString(),
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(Brand.navy))),
                Text(
                    '${p['sub'] ?? ''}${(p['state'] ?? '').toString().isNotEmpty ? ' • ${p['state']}' : ' • Kendriya'}',
                    style: const TextStyle(
                        fontSize: 12, color: Color(Brand.muted))),
              ]),
        ),
        _badge(
          failing
              ? '⚠ Fail ($fails)'
              : manual
                  ? '✋ Manual'
                  : '🤖 Auto',
          failing ? Brand.danger : manual ? 0xFFB45309 : Brand.teal,
        ),
      ]),
      if (failing && (p['lastError'] ?? '').toString().isNotEmpty) ...[
        const SizedBox(height: 5),
        Text('Aakhri galti: ${p['lastError']}',
            style:
                const TextStyle(fontSize: 12, color: Color(Brand.danger))),
      ],
      if (manual && (p['manualNote'] ?? '').toString().isNotEmpty) ...[
        const SizedBox(height: 5),
        Text('Karan: ${p['manualNote']}',
            style: const TextStyle(
                fontSize: 12, color: Color(Brand.secondary))),
      ],
      if (!checkList) ...[
        const SizedBox(height: 5),
        Text(
            'Live tender: ${(p['live'] as num? ?? 0).toInt()}${tops.isNotEmpty ? ' • $tops' : ''}',
            style: const TextStyle(
                fontSize: 13, color: Color(Brand.secondary))),
      ],
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton.icon(
          icon: const Icon(PhosphorIconsRegular.arrowSquareOut, size: 16),
          label: const Text('Kholiye'),
          onPressed: () => _openUrl(context, (p['home'] ?? '').toString()),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: const Text('Portal Directory')),
      body: _error != null
          ? Center(
              child: Text(_error!,
                  style: const TextStyle(color: Color(Brand.danger))))
          : d == null
              ? const Center(child: CircularProgressIndicator())
              : _body(d),
    );
  }

  Widget _body(Map<String, dynamic> d) {
    final portals = ((d['portals'] as List?) ?? [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();
    final news = ((d['newspapers'] as List?) ?? [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();
    final sectors = ((d['sectors'] as List?) ?? [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();
    final states = ((d['states'] as List?) ?? []).map((e) => '$e').toList();
    final failing = portals
        .where((p) => p['manual'] != true && ((p['fails'] as num? ?? 0) >= 2))
        .toList();
    final manual = portals.where((p) => p['manual'] == true).toList();
    final filtered = portals.where(_matches).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
            '✋ Roz Manual Check — ${failing.length + manual.length} jagah',
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(Brand.navy))),
        const SizedBox(height: 4),
        const Text(
            'Fail ho rahe portal pehle, phir woh jahan crawler kaam nahi karta. Tender mile to Manual Tender screen se jod dijiye.',
            style: TextStyle(fontSize: 13, color: Color(Brand.secondary))),
        const SizedBox(height: 10),
        for (final p in failing) _portalCard(p, checkList: true),
        for (final p in manual) _portalCard(p, checkList: true),
        const SizedBox(height: 14),
        const Text('🔎 Saare Portal',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(Brand.navy))),
        const SizedBox(height: 8),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Portal ka naam khojiye',
            prefixIcon:
                Icon(PhosphorIconsRegular.magnifyingGlass, size: 19),
            border: OutlineInputBorder(),
            isDense: true,
            filled: true,
            fillColor: Colors.white,
          ),
          onChanged: (v) => setState(() => _q = v),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _state,
              decoration: const InputDecoration(
                  labelText: 'Rajya',
                  border: OutlineInputBorder(),
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white),
              items: [
                const DropdownMenuItem(value: '', child: Text('Saare Rajya')),
                ...states.map(
                    (s) => DropdownMenuItem(value: s, child: Text(s))),
              ],
              onChanged: (v) => setState(() => _state = v ?? ''),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _sector,
              decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white),
              items: [
                const DropdownMenuItem(
                    value: '', child: Text('Saari Category')),
                ...sectors.map((s) => DropdownMenuItem(
                    value: (s['key'] ?? '').toString(),
                    child: Text((s['label'] ?? '').toString(),
                        overflow: TextOverflow.ellipsis))),
              ],
              onChanged: (v) => setState(() => _sector = v ?? ''),
            ),
          ),
        ]),
        SwitchListTile(
          title: const Text('Sirf manual portal',
              style: TextStyle(fontSize: 14)),
          value: _onlyManual,
          onChanged: (v) => setState(() => _onlyManual = v),
          contentPadding: EdgeInsets.zero,
        ),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text('Is filter se koi portal nahi mila.',
                style: TextStyle(fontSize: 13, color: Color(Brand.muted))),
          ),
        for (final p in filtered) _portalCard(p),
        const SizedBox(height: 14),
        const Text('📰 Akhbaar — e-Paper',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(Brand.navy))),
        const SizedBox(height: 8),
        for (final n in news)
          _adminCard([
            Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((n['name'] ?? '').toString(),
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(Brand.navy))),
                      Text('${n['area'] ?? ''} • ${n['note'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 12,
                              color: Color(Brand.secondary))),
                    ]),
              ),
              OutlinedButton(
                onPressed: () =>
                    _openUrl(context, (n['url'] ?? '').toString()),
                child: const Text('e-Paper'),
              ),
            ]),
          ]),
      ],
    );
  }
}

// ---------------- Admin: Vault ----------------

class AdminVaultScreen extends StatefulWidget {
  const AdminVaultScreen({super.key});
  @override
  State<AdminVaultScreen> createState() => _AdminVaultScreenState();
}

class _AdminVaultScreenState extends State<AdminVaultScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await fetchAdminVault();
      if (mounted) {
        setState(() {
          _rows = v;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: const Text('Document Vault')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? const Center(child: Text('Vault me abhi koi file nahi hai.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _rows.length,
                  itemBuilder: (context, i) {
                    final r = _rows[i];
                    return _adminCard([
                      Row(children: [
                        const Icon(PhosphorIconsRegular.folderOpen,
                            size: 20, color: Color(Brand.royal)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text((r['number'] ?? '').toString(),
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(Brand.navy))),
                        ),
                        _badge('${r['files']} files', Brand.royal),
                      ]),
                    ]);
                  },
                ),
    );
  }
}

// ---------------- Admin: E-Paper Review ----------------

/// Poore newspaper page ki badi photo — crop galat lage to asal notice
/// page par ungli se bada karke (zoom) jaanchne ke liye.
class EpaperPageViewer extends StatelessWidget {
  final Map<String, dynamic> candidate;
  const EpaperPageViewer({super.key, required this.candidate});

  @override
  Widget build(BuildContext context) {
    final url = mediaUrl('${candidate['pageUrl'] ?? ''}');
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(Brand.navy),
        foregroundColor: Colors.white,
        title: Text(
            '${candidate['paper'] ?? 'E-Paper'} • Page ${candidate['page'] ?? ''}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
      body: InteractiveViewer(
        minScale: 1,
        maxScale: 6,
        child: Center(
          child: Image.network(
            url,
            headers: {if (adminToken != null) 'X-Admin-Token': adminToken!},
            fit: BoxFit.contain,
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : const Center(
                    child: CircularProgressIndicator(color: Colors.white)),
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                  'Poore page ki photo nahi mili. Page ki photo 15 din tak rehti hai, uske baad saaf ho jati hai.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 13)),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminEpaperScreen extends StatefulWidget {
  const AdminEpaperScreen({super.key});
  @override
  State<AdminEpaperScreen> createState() => _AdminEpaperScreenState();
}

class _AdminEpaperScreenState extends State<AdminEpaperScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await fetchAdminEpaper();
      if (mounted) {
        setState(() {
          _items = ((r['candidates'] as List?) ?? [])
              .map((e) => (e as Map).cast<String, dynamic>())
              .toList();
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<bool> _confirm(String title, String msg) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Nahi')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Haan')),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _approve(Map<String, dynamic> c) async {
    if (!await _confirm('Tender LIVE kijiye?',
        'Ye tender approve hote hi app me sabko dikhne lagega. Photo se ank aur taarikh milaye hain na?')) {
      return;
    }
    try {
      await adminEpaperApprove((c['id'] ?? '').toString());
      if (mounted) {
        _snack(context, 'Tender LIVE ho gaya.');
        _load();
      }
    } catch (e) {
      if (mounted) _snack(context, e.toString());
    }
  }

  Future<void> _reject(Map<String, dynamic> c) async {
    if (!await _confirm(
        'Hatayein?', 'Ye candidate review soochi se hat jayega.')) {
      return;
    }
    try {
      await adminEpaperReject((c['id'] ?? '').toString());
      if (mounted) {
        _snack(context, 'Candidate hata diya.');
        _load();
      }
    } catch (e) {
      if (mounted) _snack(context, e.toString());
    }
  }

  Widget _candidateCard(Map<String, dynamic> c) {
    final s = (c['suggested'] as Map?)?.cast<String, dynamic>() ?? {};
    final status = (c['status'] ?? 'pending').toString();
    final closing = DateTime.tryParse((s['closingAt'] ?? '').toString());
    return _adminCard([
      Row(children: [
        const Icon(PhosphorIconsRegular.newspaper,
            size: 17, color: Color(Brand.royal)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
              '${c['paper'] ?? ''} • ${c['date'] ?? ''} • Page ${c['page'] ?? ''}',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(Brand.muted))),
        ),
        if (status == 'approved')
          _badge('LIVE hai', Brand.teal)
        else if (status == 'rejected')
          _badge('Hataya gaya', Brand.danger)
        else
          _badge('Review baaki', Brand.danger),
      ]),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          mediaUrl('${c['cropUrl'] ?? ''}'),
          headers: {if (adminToken != null) 'X-Admin-Token': adminToken!},
          fit: BoxFit.fitWidth,
          errorBuilder: (_, __, ___) => const Padding(
            padding: EdgeInsets.all(8),
            child: Text('Photo nahi khuli',
                style: TextStyle(fontSize: 12, color: Color(Brand.danger))),
          ),
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => EpaperPageViewer(candidate: c))),
          icon: const Icon(PhosphorIconsRegular.newspaper, size: 16),
          label: const Text('Poora Page dekhiye',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          style: TextButton.styleFrom(
              foregroundColor: const Color(Brand.royal),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2)),
        ),
      ),
      const SizedBox(height: 4),
      Text((s['title'] ?? '').toString(),
          style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(Brand.navy))),
      if ((s['org'] ?? '').toString().isNotEmpty)
        Text((s['org'] ?? '').toString(),
            style:
                const TextStyle(fontSize: 13, color: Color(Brand.muted))),
      const SizedBox(height: 6),
      Text(
          'Laagat: ${fmtInrFull((s['valueInr'] as num?)?.toInt())} • EMD: ${fmtInrFull((s['emdInr'] as num?)?.toInt())}',
          style: const TextStyle(fontSize: 13)),
      Text(
          'Aakhri taarikh: ${closing != null ? fmtDate(closing) : '—'} • ${s['state'] ?? ''}',
          style: const TextStyle(fontSize: 13)),
      if (status == 'pending') ...[
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _approve(c),
              icon: const Icon(PhosphorIconsRegular.check, size: 17),
              label: const Text('Approve'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final done = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AdminEpaperEditScreen(candidate: c)),
                );
                if (done == true && mounted) _load();
              },
              icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 17),
              label: const Text('Sudhariye'),
            ),
          ),
          IconButton(
            onPressed: () => _reject(c),
            icon: const Icon(PhosphorIconsRegular.trash,
                color: Color(Brand.danger)),
            tooltip: 'Hatayein',
          ),
        ]),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: const Text('E-Paper Review')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
                'Roz subah system akhbaaron se tender notice nikal kar yahan rakhta hai. Kuch bhi apne aap LIVE nahi hota — photo se details milayiye, phir Approve kijiye.',
                style: TextStyle(fontSize: 13, color: Color(Brand.muted))),
            const SizedBox(height: 12),
            if (_loading)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator()))
            else if (_error != null)
              _adminCard([
                Text('Data nahi aaya: $_error',
                    style: const TextStyle(
                        fontSize: 13, color: Color(Brand.danger)))
              ])
            else if (_items.isEmpty)
              _adminCard([
                const Text('Abhi koi candidate nahi hai.',
                    style: TextStyle(fontSize: 13))
              ])
            else
              ..._items.map(_candidateCard),
          ],
        ),
      ),
    );
  }
}

class AdminEpaperEditScreen extends StatefulWidget {
  final Map<String, dynamic> candidate;
  const AdminEpaperEditScreen({super.key, required this.candidate});
  @override
  State<AdminEpaperEditScreen> createState() => _AdminEpaperEditScreenState();
}

class _AdminEpaperEditScreenState extends State<AdminEpaperEditScreen> {
  final _title = TextEditingController();
  final _org = TextEditingController();
  final _refNo = TextEditingController();
  final _district = TextEditingController();
  final _location = TextEditingController();
  final _value = TextEditingController();
  final _emd = TextEditingController();
  final _url = TextEditingController();
  AppMeta? _meta;
  String _sector = 'other';
  String _state = 'Chhattisgarh';
  String _type = 'Works';
  DateTime? _closingDate;
  TimeOfDay? _closingTime;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s =
        (widget.candidate['suggested'] as Map?)?.cast<String, dynamic>() ??
            {};
    _title.text = (s['title'] ?? '').toString();
    _org.text = (s['org'] ?? '').toString();
    _refNo.text = (s['refNo'] ?? '').toString();
    _district.text = (s['district'] ?? '').toString();
    _location.text = (s['location'] ?? '').toString();
    _value.text = s['valueInr'] != null ? '${(s['valueInr'] as num).toInt()}' : '';
    _emd.text = s['emdInr'] != null ? '${(s['emdInr'] as num).toInt()}' : '';
    _url.text = (s['portalUrl'] ?? '').toString();
    _sector = (s['sector'] ?? 'other').toString();
    _state = (s['state'] ?? 'Chhattisgarh').toString();
    _type = (s['type'] ?? 'Works').toString();
    final cl = DateTime.tryParse((s['closingAt'] ?? '').toString())?.toLocal();
    if (cl != null) {
      _closingDate = DateTime(cl.year, cl.month, cl.day);
      _closingTime = TimeOfDay(hour: cl.hour, minute: cl.minute);
    }
    _initMeta();
  }

  Future<void> _initMeta() async {
    try {
      final m = await fetchMeta();
      if (mounted) setState(() => _meta = m);
    } catch (_) {}
  }

  String _p2(int v) => v.toString().padLeft(2, '0');

  Future<void> _save() async {
    if (_title.text.trim().length < 10) {
      _snack(context, 'Tender ka naam kam se kam 10 akshar ka daliye.');
      return;
    }
    if (_closingDate == null || _closingTime == null) {
      _snack(context, 'Aakhri taarikh aur samay chunein.');
      return;
    }
    final dt = DateTime(_closingDate!.year, _closingDate!.month,
        _closingDate!.day, _closingTime!.hour, _closingTime!.minute);
    if (dt.isBefore(DateTime.now())) {
      _snack(context, 'Aakhri taarikh aane wali honi chahiye.');
      return;
    }
    setState(() => _saving = true);
    try {
      await adminEpaperApprove((widget.candidate['id'] ?? '').toString(), {
        'title': _title.text.trim(),
        'org': _org.text.trim(),
        'refNo': _refNo.text.trim(),
        'type': _type,
        'sector': _sector,
        'state': _state,
        'district': _district.text.trim(),
        'location': _location.text.trim(),
        'valueInr': _value.text.trim(),
        'emdInr': _emd.text.trim(),
        'portalUrl': _url.text.trim(),
        'closingAt':
            '${dt.year}-${_p2(dt.month)}-${_p2(dt.day)}T${_p2(dt.hour)}:${_p2(dt.minute)}',
      });
      if (mounted) {
        _snack(context, 'Tender LIVE ho gaya.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) _snack(context, e.toString());
    }
    if (mounted) setState(() => _saving = false);
  }

  Widget _field(String label, TextEditingController c,
      {TextInputType? kb}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        keyboardType: kb,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sectors = _meta?.sectors ?? [];
    final states = _meta?.states.map((s) => s.name).toList() ?? [];
    if (sectors.isNotEmpty && !sectors.any((s) => s.key == _sector)) {
      _sector = sectors.first.key;
    }
    if (states.isNotEmpty && !states.contains(_state)) {
      _state = states.first;
    }
    return Scaffold(
      backgroundColor: const Color(Brand.bg),
      appBar: AppBar(title: const Text('Details Sudhariye')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              mediaUrl('${widget.candidate['cropUrl'] ?? ''}'),
              headers: {
                if (adminToken != null) 'X-Admin-Token': adminToken!
              },
              fit: BoxFit.fitWidth,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          EpaperPageViewer(candidate: widget.candidate))),
              icon: const Icon(PhosphorIconsRegular.newspaper, size: 16),
              label: const Text('Poora Page dekhiye',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              style: TextButton.styleFrom(
                  foregroundColor: const Color(Brand.royal),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2)),
            ),
          ),
          const SizedBox(height: 8),
          _field('Tender ka Naam *', _title),
          _field('Sangathan / Vibhag', _org),
          _field('Ref / NIT No.', _refNo),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white),
              items: const ['Works', 'Goods', 'Services']
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? 'Works'),
            ),
          ),
          if (sectors.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DropdownButtonFormField<String>(
                initialValue: _sector,
                decoration: const InputDecoration(
                    labelText: 'Category / Sector *',
                    border: OutlineInputBorder(),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white),
                items: sectors
                    .map((s) =>
                        DropdownMenuItem(value: s.key, child: Text(s.label)))
                    .toList(),
                onChanged: (v) => setState(() => _sector = v ?? _sector),
              ),
            ),
          if (states.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DropdownButtonFormField<String>(
                initialValue: _state,
                decoration: const InputDecoration(
                    labelText: 'Rajya *',
                    border: OutlineInputBorder(),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white),
                items: states
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _state = v ?? _state),
              ),
            ),
          _field('Zila', _district),
          _field('Jagah / Shahar', _location),
          _field('Anumaanit Laagat (₹)', _value,
              kb: TextInputType.number),
          _field('EMD (₹)', _emd, kb: TextInputType.number),
          _field('Website / Portal Link', _url),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(PhosphorIconsRegular.calendarBlank, size: 17),
                label: Text(_closingDate == null
                    ? 'Aakhri Taarikh *'
                    : fmtDate(_closingDate)),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _closingDate ??
                        DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime.now(),
                    lastDate:
                        DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) setState(() => _closingDate = d);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(PhosphorIconsRegular.clock, size: 17),
                label: Text(_closingTime == null
                    ? 'Samay *'
                    : _closingTime!.format(context)),
                onPressed: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: _closingTime ??
                        const TimeOfDay(hour: 17, minute: 0),
                  );
                  if (t != null) setState(() => _closingTime = t);
                },
              ),
            ),
          ]),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(PhosphorIconsRegular.check, size: 18),
            label: Text(_saving ? 'Ho raha hai…' : 'Approve — Tender LIVE kijiye'),
          ),
        ],
      ),
    );
  }
}
