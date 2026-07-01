class UserModel {
  final String id;
  final String name;
  final String email;
  final String password;
  final String role;
  final String? phone;
  final String? address;
  final String? location;
  final String? profileImagePath;
  final UserStats stats;
  final bool isOnline;
  final DateTime? lastSeen;

  String get country => _part(0) ?? 'India';
  String get state => _part(1) ?? 'Andhra Pradesh';
  String get district => _part(2) ?? 'Kakinada';
  String get village => _part(3) ?? (location ?? 'Thallarevu');

  String? _part(int index) {
    if (location == null || !location!.contains('|')) return null;
    final parts = location!.split('|');
    return parts.length > index ? parts[index] : null;
  }

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.role,
    this.phone,
    this.address,
    this.location,
    this.profileImagePath,
    this.isOnline = false,
    this.lastSeen,
    UserStats? stats,
  }) : stats = stats ?? UserStats();

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['_id'] ?? json['id'] ?? '',
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        password: json['password'] ?? '',
        role: json['role'] ?? '',
        phone: json['phone'],
        address: json['address'],
        location: json['location'],
        profileImagePath: json['profileImagePath'],
        isOnline: json['isOnline'] ?? false,
        lastSeen: json['lastSeen'] != null ? DateTime.parse(json['lastSeen']) : null,
        stats: UserStats.fromJson(json['stats']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'password': password,
        'role': role,
        'phone': phone,
        'address': address,
        'location': location,
        'profileImagePath': profileImagePath,
        'isOnline': isOnline,
        'lastSeen': lastSeen?.toIso8601String(),
        'stats': stats.toJson(),
      };

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? password,
    String? role,
    String? phone,
    String? address,
    String? location,
    String? profileImagePath,
    UserStats? stats,
    bool? isOnline,
    DateTime? lastSeen,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      location: location ?? this.location,
      profileImagePath: profileImagePath ?? this.profileImagePath,
      stats: stats ?? this.stats,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}

class UserStats {
  final int servicesCame;
  final int accepted;
  final int rejected;
  final int requests; // New field for pending requests
  final int servicesTaken;
  final double rating;

  UserStats({
    this.servicesCame = 0,
    this.accepted = 0,
    this.rejected = 0,
    this.requests = 0,
    this.servicesTaken = 0,
    this.rating = 0.0,
  });

  factory UserStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return UserStats();
    
    // Safer rating parsing (handles String, int, and double)
    double parseRating(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString()) ?? 0.0;
    }

    return UserStats(
      servicesCame: json['servicesCame'] ?? 0,
      accepted: json['accepted'] ?? 0,
      rejected: json['rejected'] ?? 0,
      requests: json['requests'] ?? json['pending'] ?? 0,
      servicesTaken: json['servicesTaken'] ?? 0,
      rating: parseRating(json['rating'] ?? json['avgRating'] ?? json['averageRating']),
    );
  }

  Map<String, dynamic> toJson() => {
        'servicesCame': servicesCame,
        'accepted': accepted,
        'rejected': rejected,
        'requests': requests,
        'servicesTaken': servicesTaken,
        'rating': rating,
      };

  UserStats copyWith({
    int? servicesCame,
    int? accepted,
    int? rejected,
    int? requests,
    int? servicesTaken,
    double? rating,
  }) {
    return UserStats(
      servicesCame: servicesCame ?? this.servicesCame,
      accepted: accepted ?? this.accepted,
      rejected: rejected ?? this.rejected,
      requests: requests ?? this.requests,
      servicesTaken: servicesTaken ?? this.servicesTaken,
      rating: rating ?? this.rating,
    );
  }
}
