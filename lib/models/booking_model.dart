import 'package:intl/intl.dart';
import 'service_model.dart';
import 'user_model.dart';

class BookingModel {
  final String id;
  final ServiceModel service;
  final UserModel customer;
  final String date;
  final String time;
  final String address;
  final String status;

  final int rating;
  final String review;
  final bool isRated;

  BookingModel({
    required this.id,
    required this.service,
    required this.customer,
    required this.date,
    required this.time,
    required this.address,
    required this.status,
    this.rating = 0,
    this.review = '',
    this.isRated = false,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
        id: json['_id'] ?? json['id'] ?? '',
        service: ServiceModel.fromJson(json['service']),
        customer: UserModel.fromJson(json['customer']),
        date: json['date'],
        time: json['time'],
        address: json['address'],
        status: json['status'],
        rating: json['rating'] ?? 0,
        review: json['review'] ?? '',
        isRated: json['isRated'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'service': service.toJson(),
        'customer': customer.toJson(),
        'date': date,
        'time': time,
        'address': address,
        'status': status,
        'rating': rating,
        'review': review,
        'isRated': isRated,
      };

  BookingModel copyWith({
    String? id,
    ServiceModel? service,
    UserModel? customer,
    String? date,
    String? time,
    String? address,
    String? status,
    int? rating,
    String? review,
    bool? isRated,
  }) {
    return BookingModel(
      id: id ?? this.id,
      service: service ?? this.service,
      customer: customer ?? this.customer,
      date: date ?? this.date,
      time: time ?? this.time,
      address: address ?? this.address,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      isRated: isRated ?? this.isRated,
    );
  }

  DateTime? get dateTime {
    try {
      final d = DateFormat('dd MMM yyyy').parse(date);
      final timeParts = time.split(' ');
      if (timeParts.length < 2) return null;
      
      final hm = timeParts[0].split(':');
      if (hm.length < 2) return null;
      
      var hour = int.parse(hm[0]);
      final minute = int.parse(hm[1]);
      final period = timeParts[1].toUpperCase();

      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;

      return DateTime(d.year, d.month, d.day, hour, minute);
    } catch (_) {
      return null;
    }
  }

  bool get isExpired {
    if (status != 'Pending') return false;
    final dt = dateTime;
    if (dt == null) return false;
    return DateTime.now().isAfter(dt);
  }
}
