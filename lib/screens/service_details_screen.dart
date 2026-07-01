import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/service_model.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import '../models/booking_model.dart';
import '../services/api_service.dart';
import '../utils/image_utils.dart';
import 'booking_form_screen.dart';
import 'chat_screen.dart';
import '../widgets/rating_stars.dart';
import '../main.dart';
import '../utils/location_data.dart';

class ServiceDetailsScreen extends StatefulWidget {
  final ServiceModel service;
  const ServiceDetailsScreen({super.key, required this.service});

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  late Future<List<BookingModel>> _reviewsFuture;
  int _activeTab = 0; // 0 for About, 1 for Reviews

  @override
  void initState() {
    super.initState();
    _reviewsFuture = _fetchReviews();
    locationNotifier.addListener(_onLocationChanged);
    _fetchProviderLocation();
  }

  String? _providerLocation;
  bool _isFetchingLocation = false;

  Future<void> _fetchProviderLocation() async {
    if (widget.service.providerId.isEmpty) return;
    setState(() => _isFetchingLocation = true);
    try {
      final user = await ApiService.getUserProfile(widget.service.providerId);
      if (mounted) {
        setState(() {
          _providerLocation = user.location;
          _isFetchingLocation = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching provider location: $e');
      if (mounted) setState(() => _isFetchingLocation = false);
    }
  }

  void _onLocationChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    locationNotifier.removeListener(_onLocationChanged);
    super.dispose();
  }

  Future<List<BookingModel>> _fetchReviews() async {
    final bookings = await ApiService.getBookings(serviceId: widget.service.id);
    final reviews = bookings.where((b) => b.isRated).toList();
    
    // Update global cache for other screens
    if (reviews.isNotEmpty) {
      final double totalRating = reviews.map((b) => b.rating.toDouble()).fold(0.0, (a, b) => a + b);
      ApiService.updateServiceCache(widget.service.id, totalRating / reviews.length, reviews.length);
    }
    
    return reviews;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300.0,
            floating: false,
            pinned: true,
            backgroundColor: AppTheme.primary,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (widget.service.imageUrl.trim().isNotEmpty && ImageUtils.getImage(widget.service.imageUrl) != null)
                    Image(
                      image: ImageUtils.getImage(widget.service.imageUrl)!, 
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return ImageUtils.getServicePlaceholder(widget.service.category, size: 80);
                      },
                    )
                  else
                    ImageUtils.getServicePlaceholder(widget.service.category, size: 80),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.service.category,
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.service.name,
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<List<BookingModel>>(
                      future: _reviewsFuture,
                      builder: (context, snapshot) {
                        final cachedCount = ApiService.getCachedReviewCount(widget.service.id);
                        final cachedRating = ApiService.getCachedRating(widget.service.id);
                        
                        int count = snapshot.hasData ? snapshot.data!.length : (cachedCount ?? widget.service.reviews);
                        double rating = cachedRating ?? widget.service.rating;
                        
                        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                          rating = snapshot.data!.map((b) => b.rating).reduce((a, b) => a + b) / snapshot.data!.length;
                        }
                        return Row(
                          children: [
                            RatingStars(rating: rating, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              '($count Reviews)',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    const Divider(color: AppTheme.divider),
                    const SizedBox(height: 24),
                    Text(
                      'Provider',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppTheme.primary.withOpacity(0.1),
                          backgroundImage: widget.service.providerProfileImage != null && widget.service.providerProfileImage!.isNotEmpty
                              ? (widget.service.providerProfileImage!.startsWith('data:image')
                                  ? MemoryImage(base64Decode(widget.service.providerProfileImage!.split(',').last))
                                  : NetworkImage(widget.service.providerProfileImage!) as ImageProvider)
                              : null,
                          child: (widget.service.providerProfileImage == null || widget.service.providerProfileImage!.isEmpty)
                              ? const Icon(Icons.person, color: AppTheme.primary, size: 24)
                              : null,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.service.providerName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const Text(
                                'Verified Professional',
                                style: TextStyle(color: AppTheme.success, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                         IconButton(
                           icon: const Icon(Icons.chat_bubble_outline, color: AppTheme.primary),
                           onPressed: () {
                             Navigator.push(
                               context,
                               MaterialPageRoute(
                                 builder: (context) => ChatScreen(
                                   otherId: widget.service.providerId,
                                   otherName: widget.service.providerName,
                                   otherImage: widget.service.providerProfileImage,
                                 ),
                               ),
                             );
                           },
                         ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Divider(color: AppTheme.divider),
                    const SizedBox(height: 16),
                    // Tabs
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildTabButton('About Service', 0),
                        _buildTabButton('Reviews', 1),
                      ],
                    ),
                    const SizedBox(height: 32),
                    // Tab Content
                    if (_activeTab == 0)
                      _buildAboutContent()
                    else
                      _buildReviewsContent(),
                    
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: BoxDecoration(
          color: AppTheme.background,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Price',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                Text(
                  widget.service.pricePerHour,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ValueListenableBuilder<String?>(
                    valueListenable: locationNotifier,
                    builder: (context, currentLoc, _) {
                      // Extract villages
                      final providerLocMap = LocationData.parseLocation(widget.service.location ?? _providerLocation);
                      final customerLocMap = LocationData.parseLocation(currentLoc);
                      
                      final providerVillage = providerLocMap['village']!;
                      final customerVillage = customerLocMap['village']!;
                      
                      final bool isMatch = providerVillage.toLowerCase() == customerVillage.toLowerCase();
                      
                      debugPrint('--- [Surgical] Village Match Check: Provider[$providerVillage] vs Customer[$customerVillage] -> Match: $isMatch');

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CustomButton(
                            text: 'Book Now',
                            onPressed: isMatch
                              ? () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BookingFormScreen(service: widget.service),
                                    ),
                                  );
                                }
                              : null,
                          ),
                          if (!isMatch)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                'This service is not provided in your village (${customerVillage}).\nProvider is in ${providerVillage}.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppTheme.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String title, int index) {
    final isSelected = _activeTab == index;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            if (isSelected)
              Container(
                height: 3,
                width: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutContent() {
    return Text(
      widget.service.description,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
            height: 1.5,
          ),
    );
  }

  Widget _buildReviewsContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<List<BookingModel>>(
          future: _reviewsFuture,
          builder: (context, snapshot) {
            final count = snapshot.hasData ? snapshot.data!.length : widget.service.reviews;
            double rating = widget.service.rating;
            if (snapshot.hasData && snapshot.data!.isNotEmpty) {
              rating = snapshot.data!.map((b) => b.rating).reduce((a, b) => a + b) / snapshot.data!.length;
            }
            return Row(
              children: [
                RatingStars(rating: rating, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Average ($count Reviews)',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _buildReviewsList(),
      ],
    );
  }

  Widget _buildReviewsList() {
    return FutureBuilder<List<BookingModel>>(
      future: _reviewsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const Text('No reviews yet.', style: TextStyle(color: AppTheme.textSecondary));
        }

        final reviews = snapshot.data!;
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: reviews.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final review = reviews[index];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      review.customer.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    RatingStars(
                      rating: review.rating.toDouble(),
                      size: 14,
                      showNumber: false,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  review.review.isEmpty ? 'Excellent service!' : review.review,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  review.date,
                  style: const TextStyle(color: AppTheme.divider, fontSize: 11),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
