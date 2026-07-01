class ServiceModel {
  final String id;
  final String name;
  final String providerName;
  final String providerId;
  final String? location;
  final String category;
  final double rating;
  final int reviews;
  final String pricePerHour;
  final String description;
  final String imageUrl;
  final String? providerPhone;
  final String? providerProfileImage;

  ServiceModel({
    required this.id,
    required this.name,
    required this.providerName,
    required this.providerId,
    this.location,
    required this.category,
    required this.rating,
    required this.reviews,
    required this.pricePerHour,
    required this.description,
    required this.imageUrl,
    this.providerPhone,
    this.providerProfileImage,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    // Safer rating parsing
    double parseRating(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString()) ?? 0.0;
    }

    return ServiceModel(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      providerName: json['providerName'] ?? 'Service Provider',
      providerId: json['providerId'] ?? '',
      location: json['location'],
      category: json['category'] ?? 'Service',
      rating: parseRating(json['rating'] ?? json['avgRating']),
      reviews: json['reviews'] ?? 0,
      pricePerHour: json['pricePerHour'] ?? '₹0/hr',
      description: json['description'] ?? 'No description provided.',
      imageUrl: json['imageUrl'] ?? '',
      providerPhone: json['providerPhone'],
      providerProfileImage: json['providerProfileImage'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'providerName': providerName,
        'providerId': providerId,
        'location': location,
        'category': category,
        'rating': rating,
        'reviews': reviews,
        'pricePerHour': pricePerHour,
        'description': description,
        'imageUrl': imageUrl,
        'providerPhone': providerPhone,
        'providerProfileImage': providerProfileImage,
      };
}

// Dummy Data
class DummyData {
  static final List<ServiceModel> topServices = [];

  static final List<Map<String, String>> categories = [
    {"name": "AC Repair", "icon": "assets/ac_repair.jpg"},
    {"name": "Electrician", "icon": "assets/electrical_repair.jpg"},
    {"name": "Plumbing", "icon": "assets/plumber.jpg"},
    {"name": "Cleaning", "icon": "assets/cleaning.jpg"},
    {"name": "Carpentry", "icon": "assets/carpentry.jpg"},
    {"name": "Appliance", "icon": "assets/kitchen_plumbing.jpg"},
  ];
}
