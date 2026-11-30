class NearbyWifi {
  final String ssid;
  final int rssi;
  final int frequency;
  final bool secure;

  const NearbyWifi({
    required this.ssid,
    required this.rssi,
    required this.frequency,
    required this.secure,
  });

  bool get is5g => frequency >= 4900;
  bool get is24g => frequency > 0 && frequency < 4900;

  bool get isSelectable => !is5g;

  int get _bandPriority => is24g ? 2 : (isSelectable ? 1 : 0);

  factory NearbyWifi.fromMap(Map<dynamic, dynamic> map) => NearbyWifi(
        ssid: (map['ssid'] as String? ?? '').trim(),
        rssi: (map['rssi'] as num?)?.toInt() ?? -100,
        frequency: (map['frequency'] as num?)?.toInt() ?? 0,
        secure: map['secure'] == true,
      );
}

/// Prefer known 2.4 GHz, then unknown bands, then signal strength per SSID.
List<NearbyWifi> mergeWifiScans(Iterable<NearbyWifi> raw) {
  final bySsid = <String, NearbyWifi>{};
  for (final n in raw) {
    if (n.ssid.isEmpty) continue;
    final prev = bySsid[n.ssid];
    if (prev == null ||
        n._bandPriority > prev._bandPriority ||
        (n._bandPriority == prev._bandPriority && n.rssi > prev.rssi)) {
      bySsid[n.ssid] = n;
    }
  }
  final list = bySsid.values.toList()
    ..sort((a, b) {
      final band = b._bandPriority.compareTo(a._bandPriority);
      if (band != 0) return band;
      return b.rssi.compareTo(a.rssi);
    });
  return list;
}
