class SpotifyUserProfile {
  const SpotifyUserProfile({
    required this.id,
    required this.displayName,
    this.email,
    this.avatarUrl,
    this.product,
    this.followers = 0,
  });

  final String id;
  final String displayName;
  final String? email;
  final String? avatarUrl;
  final String? product;
  final int followers;

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'email': email,
        'avatarUrl': avatarUrl,
        'product': product,
        'followers': followers,
      };

  factory SpotifyUserProfile.fromJson(Map<String, dynamic> json) {
    return SpotifyUserProfile(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? 'Spotify User',
      email: json['email']?.toString(),
      avatarUrl: json['avatarUrl']?.toString(),
      product: json['product']?.toString(),
      followers: (json['followers'] as num?)?.toInt() ?? 0,
    );
  }
}

class SpotifySession {
  const SpotifySession({
    this.clientId = '',
    this.accessToken,
    this.refreshToken,
    this.expiresAtEpochMs,
    this.profile,
    this.twoWaySyncEnabled = true,
  });

  final String clientId;
  final String? accessToken;
  final String? refreshToken;
  final int? expiresAtEpochMs;
  final SpotifyUserProfile? profile;
  final bool twoWaySyncEnabled;

  bool get isConnected =>
      accessToken != null &&
      accessToken!.isNotEmpty &&
      profile != null &&
      profile!.id.isNotEmpty;

  bool get isExpired {
    if (expiresAtEpochMs == null) return false;
    return DateTime.now().millisecondsSinceEpoch >=
        (expiresAtEpochMs! - 120000);
  }

  SpotifySession copyWith({
    String? clientId,
    String? accessToken,
    String? refreshToken,
    int? expiresAtEpochMs,
    SpotifyUserProfile? profile,
    bool? twoWaySyncEnabled,
    bool clearAuth = false,
  }) {
    return SpotifySession(
      clientId: clientId ?? this.clientId,
      accessToken: clearAuth ? null : (accessToken ?? this.accessToken),
      refreshToken: clearAuth ? null : (refreshToken ?? this.refreshToken),
      expiresAtEpochMs:
          clearAuth ? null : (expiresAtEpochMs ?? this.expiresAtEpochMs),
      profile: clearAuth ? null : (profile ?? this.profile),
      twoWaySyncEnabled: twoWaySyncEnabled ?? this.twoWaySyncEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'clientId': clientId,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresAtEpochMs': expiresAtEpochMs,
        'profile': profile?.toJson(),
        'twoWaySyncEnabled': twoWaySyncEnabled,
      };

  factory SpotifySession.fromJson(Map<String, dynamic> json) {
    final rawProfile = json['profile'];
    return SpotifySession(
      clientId: json['clientId']?.toString() ?? '',
      accessToken: json['accessToken']?.toString(),
      refreshToken: json['refreshToken']?.toString(),
      expiresAtEpochMs: (json['expiresAtEpochMs'] as num?)?.toInt(),
      profile: rawProfile is Map
          ? SpotifyUserProfile.fromJson(Map<String, dynamic>.from(rawProfile))
          : null,
      twoWaySyncEnabled: json['twoWaySyncEnabled'] != false,
    );
  }
}
