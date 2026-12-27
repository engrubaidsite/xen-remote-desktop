// Xen Remote Desktop home screen (Windows, Linux, Android).
// Developer: Claude AI | Owner: Ubaid UR Rehman | Company: UR Frequency
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common.dart';
import '../../models/peer_model.dart';
import '../../models/platform_model.dart';
import 'xen.dart';

const _green = Color(0xFF18A62A);
const _dark = Color(0xFF1F2327);

class XenHome extends StatefulWidget {
  final bool mobile;
  final List<Widget> top;
  final VoidCallback? onOpenSecurity;
  final VoidCallback? onOpenSettings;
  const XenHome(
      {Key? key,
      this.mobile = false,
      this.top = const [],
      this.onOpenSecurity,
      this.onOpenSettings})
      : super(key: key);

  @override
  State<XenHome> createState() => _XenHomeState();
}

class _XenHomeState extends State<XenHome> {
  final _addr = TextEditingController();
  bool _searching = false;
  List<Map<String, dynamic>> _found = [];
  bool _searched = false;

  @override
  void initState() {
    super.initState();
    bind.mainLoadRecentPeers();
  }

  @override
  void dispose() {
    _addr.dispose();
    super.dispose();
  }

  String get _hostName {
    try {
      return Platform.localHostname;
    } catch (_) {
      return 'This device';
    }
  }

  void _connect(String id, {bool files = false}) {
    id = id.trim();
    if (id.isEmpty) return;
    connect(context, id, isFileTransfer: files);
  }

  Future<void> _search() async {
    setState(() {
      _searching = true;
      _searched = true;
    });
    try {
      bind.mainDiscover();
    } catch (_) {}
    for (var i = 0; i < 8 && mounted; i++) {
      await Future.delayed(const Duration(milliseconds: 600));
      await _readLan();
    }
    if (mounted) setState(() => _searching = false);
  }

  Future<void> _readLan() async {
    try {
      final s = await bind.mainGetLanPeers();
      final list = (jsonDecode(s) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (mounted) setState(() => _found = list);
    } catch (_) {}
  }

  // ---------------------------------------------------------------- pieces
  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 2))
          ],
        ),
        child: child,
      );

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      );

  Widget _muted(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t,
            style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).hintColor)),
      );

  Widget _button(String text, VoidCallback? onTap,
          {bool primary = true, IconData? icon}) =>
      SizedBox(
        width: double.infinity,
        height: 44,
        child: primary
            ? ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                onPressed: onTap,
                icon: Icon(icon ?? Icons.arrow_forward, size: 18),
                label: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)))
            : OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                onPressed: onTap,
                icon: Icon(icon ?? Icons.arrow_forward, size: 18),
                label: Text(text)),
      );

  IconData _platformIcon(String p) {
    final s = p.toLowerCase();
    if (s.contains('android') || s.contains('ios')) return Icons.smartphone;
    if (s.contains('linux')) return Icons.computer;
    if (s.contains('mac')) return Icons.laptop_mac;
    return Icons.desktop_windows;
  }

  Widget _deviceRow(
      {required String name,
      required String sub,
      required String platform,
      required String target,
      VoidCallback? onRemove}) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Icon(_platformIcon(platform), color: _green, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style: const TextStyle(fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis),
            Text(sub,
                style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
                overflow: TextOverflow.ellipsis),
          ]),
        ),
        IconButton(
            tooltip: 'Send / receive files',
            onPressed: () => _connect(target, files: true),
            icon: const Icon(Icons.folder_open)),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: _green, foregroundColor: Colors.white),
          onPressed: () => _connect(target),
          child: const Text('Connect'),
        ),
        if (onRemove != null)
          IconButton(
              tooltip: 'Remove from list',
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 18)),
      ]),
    );
  }

  Widget _logoCard() => _card(
        child: Column(children: [
          Stack(children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/xen_logo.png',
                    width: widget.mobile ? 240 : 320, fit: BoxFit.contain),
              ),
            ),
            if (widget.onOpenSettings != null)
              Positioned(
                right: 0,
                top: 0,
                child: IconButton(
                    tooltip: 'Settings',
                    onPressed: widget.onOpenSettings,
                    icon: const Icon(Icons.settings)),
              ),
          ]),
          const SizedBox(height: 6),
          const Text('ACCESS • CONTROL • ANYWHERE',
              style: TextStyle(
                  letterSpacing: 2.5, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
      );

  Widget _thisDeviceCard() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title(widget.mobile ? '📱 This phone' : '🖥 This computer'),
          _muted(widget.mobile
              ? 'Let your PCs and other phones control this phone.'
              : 'Let your phones and other PCs control this computer.'),
          Text(_hostName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          XenLocalInfo(onEdit: widget.onOpenSecurity),
          if (widget.mobile)
            _muted('\nTo share this phone\'s screen, open the "Share screen" tab below.'),
          const SizedBox(height: 12),
          if (widget.onOpenSecurity != null)
            _button('Password, trusted devices & settings', widget.onOpenSecurity,
                icon: Icons.key),
        ]),
      );

  Widget _connectCard() {
    final rows = <Widget>[];
    if (_searched && !_searching && _found.isEmpty) {
      rows.add(_muted(
          '\nNothing found. Check that Xen is open on the other device and you are on the same Wi-Fi.'));
    }
    for (final p in _found) {
      final ip = (p['ip'] ?? '').toString();
      final name = (p['hostname'] ?? '').toString().isNotEmpty
          ? p['hostname'].toString()
          : (p['id'] ?? '').toString();
      rows.add(_deviceRow(
        name: name,
        sub: '${p['platform'] ?? ''}${ip.isNotEmpty ? ' · $ip' : ''}',
        platform: (p['platform'] ?? '').toString(),
        target: ip.isNotEmpty ? ip : (p['id'] ?? '').toString(),
      ));
    }
    return _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title(widget.mobile ? '🖥 Connect to a device' : '📱 Connect to a device'),
        _muted(
            'Control another PC or phone running Xen on the same network. Type its password once; after that it\'s one click.'),
        _button(_searching ? 'Searching…' : 'Find devices on this network',
            _searching ? null : _search,
            icon: Icons.search),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _addr,
              onSubmitted: (v) => _connect(v),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'or type an address, e.g. 192.168.1.20',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
              onPressed: () => _connect(_addr.text), child: const Text('Connect')),
        ]),
        ...rows,
      ]),
    );
  }

  Widget _myDevicesCard() {
    return ChangeNotifierProvider<Peers>.value(
      value: gFFI.recentPeersModel,
      child: Consumer<Peers>(builder: (context, model, _) {
        final peers = model.peers;
        return _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _title('⭐ My devices'),
            if (peers.isEmpty)
              _muted('No saved devices yet. Find or add one above.'),
            for (final Peer p in peers)
              _deviceRow(
                name: p.alias.isNotEmpty
                    ? p.alias
                    : (p.hostname.isNotEmpty ? p.hostname : p.id),
                sub: '${p.platform.isNotEmpty ? '${p.platform} · ' : ''}${p.id}',
                platform: p.platform,
                target: p.id,
                onRemove: () async {
                  await bind.mainRemovePeer(id: p.id);
                  bind.mainLoadRecentPeers();
                },
              ),
          ]),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(widget.mobile ? 12 : 18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 940),
            child: LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth > 700;
              const gap = SizedBox(height: 14, width: 14);
              return Column(children: [
                ...widget.top,
                _logoCard(),
                gap,
                if (wide)
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(child: _thisDeviceCard()),
                      gap,
                      Expanded(child: _connectCard()),
                    ]),
                  )
                else ...[
                  if (!widget.mobile) _thisDeviceCard(),
                  if (!widget.mobile) gap,
                  _connectCard(),
                  if (widget.mobile) gap,
                  if (widget.mobile) _thisDeviceCard(),
                ],
                gap,
                _myDevicesCard(),
                gap,
                _card(child: xenAboutLines()),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}
