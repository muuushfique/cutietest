class SubsonicConfig {
  const SubsonicConfig({
    this.serverUrl = '',
    this.username = '',
    this.password = '',
    this.enabled = false,
    this.serverName,
  });

  final String serverUrl;
  final String username;
  final String password;
  final bool enabled;
  final String? serverName;

  bool get isConfigured =>
      enabled &&
      serverUrl.trim().isNotEmpty &&
      username.trim().isNotEmpty &&
      password.isNotEmpty;

  String get normalizedUrl {
    var url = serverUrl.trim();
    if (url.isNotEmpty && !url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  SubsonicConfig copyWith({
    String? serverUrl,
    String? username,
    String? password,
    bool? enabled,
    String? serverName,
  }) {
    return SubsonicConfig(
      serverUrl: serverUrl ?? this.serverUrl,
      username: username ?? this.username,
      password: password ?? this.password,
      enabled: enabled ?? this.enabled,
      serverName: serverName ?? this.serverName,
    );
  }

  Map<String, dynamic> toJson() => {
        'serverUrl': serverUrl,
        'username': username,
        'password': password,
        'enabled': enabled,
        'serverName': serverName,
      };

  factory SubsonicConfig.fromJson(Map<String, dynamic> json) {
    return SubsonicConfig(
      serverUrl: json['serverUrl']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      enabled: json['enabled'] == true,
      serverName: json['serverName']?.toString(),
    );
  }
}
