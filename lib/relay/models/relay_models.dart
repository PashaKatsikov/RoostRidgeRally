enum LaneRoute {
  native,
  portal,
  undecided;

  String get storageValue => switch (this) {
    LaneRoute.native => 'native',
    LaneRoute.portal => 'portal',
    LaneRoute.undecided => 'undecided',
  };

  static LaneRoute parse(String? value) => switch (value) {
    'portal' || 'web' => LaneRoute.portal,
    'native' || 'game' => LaneRoute.native,
    _ => LaneRoute.undecided,
  };
}

class RelayReply {
  const RelayReply({
    required this.accepted,
    this.url,
    this.expiresAt,
    this.reason,
  });

  factory RelayReply.fromJson(Map<String, dynamic> json) {
    final rawExpiry = json['expires'];
    return RelayReply(
      accepted: json['ok'] == true,
      url: json['url'] is String ? json['url'] as String : null,
      expiresAt: rawExpiry is num
          ? rawExpiry.toInt()
          : int.tryParse(rawExpiry?.toString() ?? ''),
      reason: json['message']?.toString(),
    );
  }

  factory RelayReply.rejected(String reason) =>
      RelayReply(accepted: false, reason: reason);

  final bool accepted;
  final String? url;
  final int? expiresAt;
  final String? reason;

  bool get hasDestination => accepted && (url?.isNotEmpty ?? false);
}

sealed class RelayDestination {
  const RelayDestination();
}

final class NativeLane extends RelayDestination {
  const NativeLane();
}

final class PortalLane extends RelayDestination {
  const PortalLane(this.url, {this.coldLaunch = false});

  final String url;
  final bool coldLaunch;
}

final class OfflineLane extends RelayDestination {
  const OfflineLane({required this.returnToNative});

  final bool returnToNative;
}
