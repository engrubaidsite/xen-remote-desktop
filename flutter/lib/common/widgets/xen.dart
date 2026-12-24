// Xen Remote Desktop: About details and the trusted-device list.
// Developer: Claude AI | Owner: Ubaid UR Rehman | Company: UR Frequency
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../common.dart';
import '../../models/platform_model.dart';

const kXenAppName = 'Xen Remote Desktop';
const kXenTagline = 'Access • Control • Anywhere';
const kXenDeveloper = 'Claude AI';
const kXenOwner = 'Ubaid UR Rehman';
const kXenCompany = 'UR Frequency';
const kXenOwnerSite = 'https://urubaid.site';
const kXenCompanySite = 'https://urubaid.site/urfrequency';
const kXenOptionTrusted = 'xen-trusted';
const kXenOptionBlocked = 'xen-blocked';

Widget xenAboutLines() {
  const linkStyle = TextStyle(decoration: TextDecoration.underline);
  Widget row(String k, String v, [String? link]) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 90,
              child: Text(k,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Color(0xFF0F7D1D)))),
          Flexible(
            child: link == null
                ? Text(v)
                : InkWell(
                    onTap: () => launchUrlString(link),
                    child: Text(v, style: linkStyle)),
          ),
        ]),
      );
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text(kXenAppName,
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
    const Text(kXenTagline, style: TextStyle(letterSpacing: 1.5)),
    const SizedBox(height: 8),
    row('Developer', kXenDeveloper),
    row('Owner', '$kXenOwner — urubaid.site', kXenOwnerSite),
    row('Company', '$kXenCompany — urubaid.site/urfrequency', kXenCompanySite),
    row('©', '${DateTime.now().year} $kXenOwner · $kXenCompany'),
    const SizedBox(height: 4),
    const Text(
        'Based on RustDesk (AGPL-3.0). Source code: github.com/engrubaidsite/xen-remote-desktop',
        style: TextStyle(fontSize: 12, color: Colors.grey)),
  ]);
}

/// Devices that connected with the password. Removing one blocks it until it is allowed again.
class XenTrustedDevices extends StatefulWidget {
  const XenTrustedDevices({Key? key}) : super(key: key);

  @override
  State<XenTrustedDevices> createState() => _XenTrustedDevicesState();
}

class _XenTrustedDevicesState extends State<XenTrustedDevices> {
  Map<String, dynamic> _trusted = {};
  List<String> _blocked = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    Map<String, dynamic> t = {};
    List<String> b = [];
    try {
      final s = await bind.mainGetOption(key: kXenOptionTrusted);
      if (s.isNotEmpty) t = Map<String, dynamic>.from(jsonDecode(s));
    } catch (_) {}
    try {
      final s = await bind.mainGetOption(key: kXenOptionBlocked);
      if (s.isNotEmpty) b = List<String>.from(jsonDecode(s));
    } catch (_) {}
    if (mounted) {
      setState(() {
        _trusted = t;
        _blocked = b;
      });
    }
  }

  Future<void> _save() async {
    await bind.mainSetOption(key: kXenOptionTrusted, value: jsonEncode(_trusted));
    await bind.mainSetOption(key: kXenOptionBlocked, value: jsonEncode(_blocked));
    await _load();
  }

  String _date(dynamic secs) {
    if (secs is! num) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(secs.toInt() * 1000);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      const Text(
          'Devices that typed your password. They reconnect without asking again. '
          'Remove a device to block it right away, even if it saved the password.',
          style: TextStyle(fontSize: 13, color: Colors.grey)),
      const SizedBox(height: 6),
    ];
    if (_trusted.isEmpty && _blocked.isEmpty) {
      rows.add(const Text('No devices yet.'));
    }
    final ids = _trusted.keys.where((id) => !_blocked.contains(id)).toList();
    for (final id in ids) {
      final v = _trusted[id] is Map ? _trusted[id] as Map : {};
      rows.add(ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.verified_user, color: Color(0xFF18A62A)),
        title: Text('${v['name'] ?? id}  ($id)'),
        subtitle: Text('Last connected: ${_date(v['last'])}'),
        trailing: TextButton(
          onPressed: () async {
            _blocked.add(id);
            await _save();
            showToast('Removed. ${v['name'] ?? id} can no longer connect.');
          },
          child: const Text('Remove', style: TextStyle(color: Colors.red)),
        ),
      ));
    }
    for (final id in List<String>.from(_blocked)) {
      final v = _trusted[id] is Map ? _trusted[id] as Map : {};
      rows.add(ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.block, color: Colors.red),
        title: Text('${v['name'] ?? id}  ($id) — removed'),
        trailing: Wrap(children: [
          TextButton(
            onPressed: () async {
              _blocked.remove(id);
              await _save();
            },
            child: const Text('Allow again'),
          ),
          TextButton(
            onPressed: () async {
              _blocked.remove(id);
              _trusted.remove(id);
              await _save();
            },
            child: const Text('Forget'),
          ),
        ]),
      ));
    }
    rows.add(Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
          onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Refresh')),
    ));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
  }
}
