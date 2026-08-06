import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config.dart';
import '../models/device.dart';
import '../models/request.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/socket_service.dart';
import '../services/rustdesk_engine.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<Device> _devices = [];
  List<ConnectionRequest> _incoming = [];
  List<ConnectionRequest> _sent = [];
  bool _loading = true;
  StreamSubscription? _socketSub;
  Process? _activeSession;
  String? _activeSessionId;
  bool _registered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    final engine = context.read<RustDeskEngine>();
    final peerId = await engine.startServer();
    await _registerDevice(peerId);
    _setupSocket();
    _load();
  }

  Future<void> _registerDevice(String? peerId) async {
    if (_registered) return;
    try {
      final api = context.read<ApiService>();
      final hostname = Platform.localHostname;
      final os = '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';

      final effectiveId = peerId ?? 'pending_${hostname}_${DateTime.now().millisecondsSinceEpoch}';

      await api.post('/devices/register', {
        'rustdeskId': effectiveId,
        'hostname': hostname,
        'os': os,
        'clientVersion': '1.0.0',
      });
      _registered = true;
    } catch (e) {
      debugPrint('Device registration skipped: $e');
    }
  }

  void _setupSocket() {
    final auth = context.read<AuthService>();
    final socket = context.read<SocketService>();
    if (auth.token != null) socket.connect(auth.token!);
    _socketSub = socket.events.listen((event) {
      final type = event['type'] as String?;
      if (type == 'request_accepted') {
        _onRequestAccepted(event);
      } else {
        _load();
      }
    });
  }

  void _onRequestAccepted(Map<String, dynamic> event) {
    final sessionId = event['sessionId'] as String?;
    final rustdeskId = event['rustdeskId'] as String?;
    if (sessionId != null && rustdeskId != null) {
      _startRemoteSession(sessionId, rustdeskId);
    }
  }

  Future<void> _startRemoteSession(String sessionId, String rustdeskId) async {
    final engine = context.read<RustDeskEngine>();
    try {
      final process = await engine.launchConnection(rustdeskId);
      setState(() {
        _activeSession = process;
        _activeSessionId = sessionId;
      });
      process.exitCode.then((_) {
        if (mounted) {
          setState(() { _activeSession = null; _activeSessionId = null; });
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start session: $e'), backgroundColor: Colors.red.shade800),
        );
      }
    }
  }

  Future<void> _load() async {
    final api = context.read<ApiService>();
    try {
      final devData = await api.getList('/requests/accessible');
      final reqData = await api.getList('/requests/incoming');
      final sentData = await api.getList('/requests/sent');
      if (mounted) {
        setState(() {
          _devices = devData.map((d) => Device.fromJson(d)).toList();
          _incoming = reqData.map((r) => ConnectionRequest.fromJson(r)).toList();
          _sent = sentData.map((r) => ConnectionRequest.fromJson(r)).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendRequest(String toUserId, String deviceId) async {
    final api = context.read<ApiService>();
    try {
      await api.post('/requests/send', {'toUserId': toUserId, 'deviceId': deviceId});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request sent'), backgroundColor: Color(0xFF1E3A5F)),
        );
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red.shade800),
        );
      }
    }
  }

  Future<void> _respond(String requestId, String action) async {
    final api = context.read<ApiService>();
    try {
      final result = await api.post('/requests/$requestId/$action', {});
      if (action == 'accept' && result['sessionId'] != null && result['rustdeskId'] != null) {
        _startRemoteSession(result['sessionId'], result['rustdeskId']);
      }
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red.shade800),
        );
      }
    }
  }

  Future<void> _endSession() async {
    if (_activeSessionId == null) return;
    try {
      await context.read<ApiService>().post('/sessions/$_activeSessionId/end', {});
      _activeSession?.kill();
    } catch (_) {}
    setState(() { _activeSession = null; _activeSessionId = null; });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final engine = context.watch<RustDeskEngine>();

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF18181B),
        title: Row(children: [
          Container(width: 32, height: 32, decoration: BoxDecoration(
            color: const Color(0xFF1E3A5F), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.desktop_windows_rounded, color: Color(0xFF3B82F6), size: 18)),
          const SizedBox(width: 10),
          const Text(AppConfig.appName, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(width: 12),
          _engineBadge(engine),
        ]),
        actions: [
          if (_activeSession != null)
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: ActionChip(
                avatar: const Icon(Icons.screen_share, size: 16, color: Color(0xFF22C55E)),
                label: const Text('Session Active', style: TextStyle(color: Color(0xFF22C55E), fontSize: 12)),
                onPressed: () => _endSession(),
                backgroundColor: const Color(0xFF052E16),
                side: const BorderSide(color: Color(0xFF166534)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(children: [
              Text(auth.email ?? '', style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 12)),
              const SizedBox(width: 12),
              TextButton(onPressed: _doLogout, child: const Text('Logout', style: TextStyle(color: Color(0xFFEF4444))))
            ]),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF3B82F6)))
          : _activeSession != null
              ? _sessionOverlay()
              : _mainView(),
    );
  }

  Widget _engineBadge(RustDeskEngine engine) {
    Color color;
    String text;
    switch (engine.state) {
      case EngineState.running: color = const Color(0xFF22C55E); text = 'Engine OK'; break;
      case EngineState.ready: color = const Color(0xFFF59E0B); text = 'Ready'; break;
      case EngineState.downloading: color = const Color(0xFF3B82F6); text = 'Downloading...'; break;
      case EngineState.error: color = const Color(0xFFEF4444); text = 'Error'; break;
      default: color = const Color(0xFF71717A); text = 'Setting up...';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(100)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _sessionOverlay() => Container(
    color: const Color(0xFF09090B),
    child: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 96, height: 96,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)]),
            borderRadius: BorderRadius.circular(24)),
          child: const Icon(Icons.desktop_windows, size: 48, color: Colors.white),
        ),
        const SizedBox(height: 28),
        const Text('Remote Session Active',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF052E16), borderRadius: BorderRadius.circular(100),
            border: Border.all(color: const Color(0xFF166534))),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.fiber_manual_record, size: 8, color: Color(0xFF22C55E)),
            SizedBox(width: 8),
            Text('Connected', style: TextStyle(color: Color(0xFF22C55E), fontSize: 14, fontWeight: FontWeight.w600)),
          ]),
        ),
        const SizedBox(height: 16),
        const Text('The remote desktop window is open.\nYou are now controlling the remote computer.',
          textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 14)),
        const SizedBox(height: 40),
        ElevatedButton.icon(
          onPressed: _endSession,
          icon: const Icon(Icons.call_end, size: 20),
          label: const Text('End Session', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFEF4444),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ]),
    ),
  );

  Widget _mainView() => Row(children: [
    Expanded(flex: 3, child: _devicesPanel()),
    Container(width: 1, color: const Color(0xFF27272A)),
    Expanded(flex: 2, child: _requestsPanel()),
  ]);

  Widget _devicesPanel() {
    if (_devices.isEmpty && !_loading) return _emptyDevices();
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Accessible Devices', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 4),
        Text('${_devices.length} device${_devices.length != 1 ? 's' : ''} available',
          style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 13)),
        const SizedBox(height: 20),
        Expanded(child: RefreshIndicator(
          color: const Color(0xFF3B82F6),
          onRefresh: _load,
          child: ListView.builder(
            itemCount: _devices.length,
            itemBuilder: (_, i) => _deviceCard(_devices[i]),
          ),
        )),
      ]),
    );
  }

  Widget _deviceCard(Device d) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF27272A)),
      ),
      child: Row(children: [
        Container(width: 10, height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle,
            color: d.isOnline ? const Color(0xFF22C55E) : const Color(0xFF71717A))),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 2),
            Text('${d.ownerEmail ?? "Unassigned"}${d.os != null ? "  ·  ${d.os}" : ""}',
              style: const TextStyle(color: Color(0xFF71717A), fontSize: 12)),
          ]),
        ),
        if (d.canConnect)
          IconButton(
            icon: const Icon(Icons.send_rounded, color: Color(0xFF3B82F6), size: 20),
            tooltip: 'Request Connection',
            onPressed: () => _confirmSend(d),
          ),
      ]),
    );
  }

  void _confirmSend(Device d) {
    final targetEmail = d.ownerEmail;
    if (targetEmail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This device is not assigned to any user yet'), backgroundColor: Color(0xFF7F1D1D)),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Send Connection Request', style: TextStyle(color: Colors.white)),
        content: Text(
          'Request access to "${d.name}" from ${d.ownerEmail ?? "this user"}?\n\nThey must accept before the session starts.',
          style: const TextStyle(color: Color(0xFFA1A1AA)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () { Navigator.pop(ctx); _sendRequest(targetEmail, d.id); },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6)),
            child: const Text('Send Request', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _emptyDevices() => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.desktop_windows_outlined, size: 64, color: Colors.grey.shade700),
      const SizedBox(height: 16),
      const Text('No devices available yet', style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 16)),
      const SizedBox(height: 4),
      const Text('Ask your admin to grant you access', style: TextStyle(color: Color(0xFF71717A), fontSize: 13)),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: _load,
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6)),
        child: const Text('Refresh')),
    ]),
  );

  Widget _requestsPanel() => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Incoming Requests', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
      const SizedBox(height: 4),
      Text('${_incoming.length} pending',
        style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 13)),
      const SizedBox(height: 16),
      Expanded(child: _incoming.isEmpty ? _emptyIncoming() : ListView(
        children: [
          ..._incoming.map((r) => _requestCard(r)),
          if (_sent.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text('Sent Requests', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFFA1A1AA))),
            const SizedBox(height: 8),
            ..._sent.where((s) => s.status == 'pending').map((r) => _sentCard(r)),
          ],
        ],
      )),
    ]),
  );

  Widget _requestCard(ConnectionRequest r) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF1A1A1E), borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF1E3A5F)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const CircleAvatar(radius: 14, backgroundColor: Color(0xFF1E3A5F), child: Icon(Icons.person, size: 16, color: Color(0xFF3B82F6))),
        const SizedBox(width: 10),
        Text(r.fromUserEmail ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 6),
      Text('wants to connect to ${r.deviceName ?? "device"}',
        style: const TextStyle(color: Color(0xFF71717A), fontSize: 13)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: ElevatedButton(
          onPressed: () => _respond(r.id, 'accept'),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF22C55E), padding: const EdgeInsets.symmetric(vertical: 10)),
          child: const Text('Accept', style: TextStyle(fontWeight: FontWeight.w600)),
        )),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton(
          onPressed: () => _respond(r.id, 'reject'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFEF4444),
            side: const BorderSide(color: Color(0xFFEF4444)),
            padding: const EdgeInsets.symmetric(vertical: 10)),
          child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.w600)),
        )),
      ]),
    ]),
  );

  Widget _sentCard(ConnectionRequest r) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF1A1A1E), borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFF27272A)),
    ),
    child: Row(children: [
      const Icon(Icons.send_outlined, size: 16, color: Color(0xFFF59E0B)),
      const SizedBox(width: 8),
      Expanded(child: Text('To ${r.toUserEmail ?? ""} — ${r.deviceName ?? ""}',
        style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 13))),
      Text(r.status.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
        color: r.status == 'pending' ? const Color(0xFFF59E0B) : const Color(0xFF71717A))),
    ]),
  );

  Widget _emptyIncoming() => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade700),
      const SizedBox(height: 12),
      const Text('No pending requests', style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 14)),
    ]),
  );

  void _doLogout() {
    context.read<RustDeskEngine>().stopServer();
    context.read<SocketService>().disconnect();
    context.read<AuthService>().logout();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _socketSub?.cancel();
    _activeSession?.kill();
    super.dispose();
  }
}