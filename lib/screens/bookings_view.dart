import 'dart:async';
import 'package:flutter/material.dart';
import '../models/booking_model.dart';
import 'chat_screen.dart';
import '../models/user_model.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../utils/image_utils.dart';
import '../widgets/rating_stars.dart';

class BookingsView extends StatefulWidget {
  final String? initialFilter;
  const BookingsView({super.key, this.initialFilter});

  @override
  State<BookingsView> createState() => _BookingsViewState();
}

class _BookingsViewState extends State<BookingsView> {
  late Future<List<BookingModel>> _bookingsFuture;
  UserModel? _currentUser;
  Timer? _pollingTimer;
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _currentUser = localStorageService.getUser();
    _selectedFilter = bookingFilterNotifier.value ?? widget.initialFilter ?? 'All';
    _loadBookings(showLoading: true);
    bookingFilterNotifier.addListener(_handleFilterUpdate);
  }

  void _handleFilterUpdate() {
    if (bookingFilterNotifier.value != null && mounted) {
      setState(() {
        _selectedFilter = bookingFilterNotifier.value!;
      });
      // Clear notifier so it doesn't re-trigger on next focus unless intended
      // bookingFilterNotifier.value = null; // No, maybe keep it. 
    }
  }

  @override
  void dispose() {
    bookingFilterNotifier.removeListener(_handleFilterUpdate);
    _pollingTimer?.cancel();
    super.dispose();
  }


  void _loadBookings({bool showLoading = false}) {
    if (showLoading) {
      setState(() {
        _bookingsFuture = _fetchBookings();
      });
    } else {
      _bookingsFuture = _fetchBookings();
      setState(() {});
    }
  }

  Future<List<BookingModel>> _fetchBookings() {
    if (_currentUser?.role.toLowerCase() == 'servicer') {
      return ApiService.getBookings(providerId: _currentUser!.id);
    } else {
      return ApiService.getBookings(customerId: _currentUser!.id);
    }
  }

  void _updateStatus(String bookingId, String status) async {
    try {
      await ApiService.updateBookingStatus(bookingId, status);
      _loadBookings(showLoading: false); // Promptly update the list
      ApiService.refreshUserData(); // Background refresh for stats
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update: $e', style: const TextStyle(color: AppTheme.error))));
      }
    }
  }

  bool _canRate(BookingModel booking) {
    if (_currentUser?.role.toLowerCase() == 'servicer') return false;
    if (booking.status != 'Accepted' || booking.isRated) return false;
    
    final bookingDateTime = booking.dateTime;
    if (bookingDateTime == null) return false;
    
    return DateTime.now().isAfter(bookingDateTime);
  }

  void _showRatingDialog(BookingModel booking) {
    int selectedRating = 5;
    final TextEditingController reviewController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Rate Service'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('How was your experience?'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) => IconButton(
                  icon: Icon(
                    index < selectedRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 32,
                  ),
                  onPressed: () => setState(() => selectedRating = index + 1),
                )),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reviewController,
                decoration: InputDecoration(
                  hintText: 'Write a review (optional)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ApiService.submitRating(booking.id, selectedRating, reviewController.text);
                  
                  // Proactively trigger a refresh of services to get the new rating
                  unawaited(ApiService.getServices()); 
                  
                  if (mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Thank you for your rating!'),
                      duration: Duration(seconds: 1),
                    ));
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
              child: const Text('Submit & Complete'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isProvider = _currentUser?.role.toLowerCase() == 'servicer';

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          _loadBookings(showLoading: false);
          await _bookingsFuture;
        },
        color: AppTheme.primary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Text(
              'My Bookings',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28),
            ),
          ),
          if (isProvider) 
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'Pending', 'Jobs Done', 'Rejected'].map((filter) {
                    final isSelected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(filter, style: TextStyle(
                          color: isSelected ? Colors.white : AppTheme.textPrimary,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        )),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() => _selectedFilter = filter);
                        },
                        selectedColor: AppTheme.primary,
                        checkmarkColor: Colors.white,
                        backgroundColor: AppTheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: isSelected ? AppTheme.primary : AppTheme.divider),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<BookingModel>>(
              future: _bookingsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: AppTheme.error)));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 60, color: AppTheme.textSecondary),
                        SizedBox(height: 16),
                        Text(
                          'No bookings yet.',
                          style: TextStyle(fontSize: 18, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  );
                } else {
                  final allBookings = snapshot.data!;
                  final _bookings = allBookings.where((b) {
                    if (_selectedFilter == 'All') return true;
                    if (_selectedFilter == 'Pending') return b.status == 'Pending' && !b.isExpired;
                    if (_selectedFilter == 'Jobs Done') return b.status == 'Accepted' || b.status == 'Completed';
                    if (_selectedFilter == 'Rejected') return b.status == 'Rejected' || b.status == 'Didn\'t Respond';
                    return true;
                  }).toList();

                  if (_bookings.isEmpty) {
                    return Center(
                      child: Text('No $_selectedFilter bookings.', 
                          style: const TextStyle(color: AppTheme.textSecondary)),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
                    itemCount: _bookings.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final booking = _bookings[index];
                      // Show Provider Name to Customer, and Customer Name to Provider
                      final nameToShow = isProvider ? booking.customer.name : booking.service.providerName;
                      final subText = booking.service.name;
                      
                      // Role-specific image (Provider sees Customer, Customer sees Provider)
                      final String? profileImg = isProvider 
                        ? booking.customer.profileImagePath 
                        : booking.service.providerProfileImage;
                      final String serviceImg = booking.service.imageUrl;

                      return InkWell(
                        onTap: () => _showBookingDetails(booking),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: AppTheme.primary.withOpacity(0.1),
                                  image: ImageUtils.getImage(profileImg) != null
                                      ? DecorationImage(
                                          image: ImageUtils.getImage(profileImg)!,
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                                child: (profileImg == null || profileImg.isEmpty) 
                                  ? const Icon(Icons.person, color: AppTheme.primary) 
                                  : null,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      nameToShow,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      subText,
                                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "${booking.date} at ${booking.time}",
                                      style: TextStyle(color: AppTheme.primary.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (booking.status == 'Pending') ...[
                                if (booking.isExpired) 
                                  _buildStatusBadge('Didn\'t Respond')
                                else if (isProvider) ...[
                                  _buildCircularAction(
                                    icon: Icons.close_rounded,
                                    color: AppTheme.error,
                                    onTap: () => _updateStatus(booking.id, 'Rejected'),
                                  ),
                                  const SizedBox(width: 8),
                                  _buildCircularAction(
                                    icon: Icons.check_rounded,
                                    color: AppTheme.success,
                                    onTap: () => _updateStatus(booking.id, 'Accepted'),
                                  ),
                                ] else
                                  _buildStatusBadge(booking.status),
                              ] else if (_canRate(booking))
                                _buildCircularAction(
                                  icon: Icons.star_rounded,
                                  color: Colors.amber,
                                  onTap: () => _showRatingDialog(booking),
                                )
                              else 
                                _buildStatusBadge(booking.status),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }
              },
            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularAction({required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }

  void _showBookingDetails(BookingModel booking) {
    final bool isProvider = _currentUser?.role == 'Servicer';
    final String? profileImg = isProvider 
        ? booking.customer.profileImagePath 
        : booking.service.providerProfileImage;
    final String serviceImg = booking.service.imageUrl;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.divider, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  Center(
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: AppTheme.primary.withOpacity(0.1),
                        image: ImageUtils.getImage(profileImg) != null
                            ? DecorationImage(
                                image: ImageUtils.getImage(profileImg)!,
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: (profileImg == null || profileImg.isEmpty) 
                        ? const Icon(Icons.person, size: 40, color: AppTheme.primary) 
                        : null,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(child: _buildStatusBadge(booking.status)),
                  const SizedBox(height: 16),
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isProvider ? booking.customer.name : booking.service.providerName,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.chat_bubble_outline, color: AppTheme.primary),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChatScreen(
                                  otherId: isProvider ? booking.customer.id : booking.service.providerId,
                                  otherName: isProvider ? booking.customer.name : booking.service.providerName,
                                  otherImage: isProvider ? booking.customer.profileImagePath : booking.service.providerProfileImage,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  Center(
                    child: Text(
                      booking.service.name,
                      style: const TextStyle(fontSize: 16, color: AppTheme.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Role-specific Mobile Info
                  _buildDetailRow(
                    Icons.phone_outlined, 
                    _currentUser?.role == 'Servicer' ? "Customer Contact" : "Service Provider Contact", 
                    ((_currentUser?.role == 'Servicer' ? booking.customer.phone : booking.service.providerPhone)?.isNotEmpty == true) 
                        ? (isProvider ? booking.customer.phone! : booking.service.providerPhone!) 
                        : "Contact via chat",
                  ),
                  // Provider sees specific schedule and address
                  if (isProvider) ...[
                    const SizedBox(height: 16),
                    _buildDetailRow(Icons.calendar_today_outlined, "Schedule", "${booking.date} at ${booking.time}"),
                    const SizedBox(height: 16),
                    _buildDetailRow(Icons.location_on_outlined, "Address", booking.address, isAddress: true),
                  ],
                  const SizedBox(height: 32),
                  if (booking.status == 'Pending' && isProvider) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () { _updateStatus(booking.id, 'Rejected'); Navigator.pop(context); },
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error.withOpacity(0.1), foregroundColor: AppTheme.error, elevation: 0),
                            child: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () { _updateStatus(booking.id, 'Accepted'); Navigator.pop(context); },
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success, foregroundColor: Colors.white, elevation: 0),
                            child: const Text('Accept'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_canRate(booking)) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _showRatingDialog(booking),
                        icon: const Icon(Icons.star_rounded),
                        label: const Text('Rate & Mark Completed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                  if (booking.isRated) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('Your Rating: ', style: TextStyle(fontWeight: FontWeight.bold)),
                              RatingStars(
                                rating: booking.rating.toDouble(),
                                size: 16,
                                showNumber: false,
                              ),
                            ],
                          ),
                          if (booking.review.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text('"${booking.review}"', style: const TextStyle(fontStyle: FontStyle.italic)),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool isAddress = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 20, color: AppTheme.primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              const SizedBox(height: 4),
              Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: isAddress ? 1.4 : 1.2)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;
    switch (status) {
      case 'Completed':
        bgColor = AppTheme.primary.withOpacity(0.1);
        textColor = AppTheme.primary;
        break;
      case 'Accepted':
        bgColor = AppTheme.success.withOpacity(0.1);
        textColor = AppTheme.success;
        break;
      case 'Rejected':
        bgColor = AppTheme.error.withOpacity(0.1);
        textColor = AppTheme.error;
        break;
      case 'Didn\'t Respond':
        bgColor = AppTheme.error.withOpacity(0.1);
        textColor = AppTheme.error;
        break;
      case 'Pending':
      default:
        bgColor = AppTheme.warning.withOpacity(0.1);
        textColor = AppTheme.warning;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}

