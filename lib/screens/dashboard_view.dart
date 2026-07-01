import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import '../models/service_model.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../main.dart';
import '../services/api_service.dart';
import 'dart:async' as java_timer;
import '../utils/responsive.dart';
import '../utils/image_utils.dart';
import 'profile_view.dart';
import 'categories_view.dart';
import 'service_details_screen.dart';

class DashboardView extends StatefulWidget {
  final Function(int)? onTabSwitch;
  const DashboardView({super.key, this.onTabSwitch});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final _searchController = TextEditingController();
  int _currentBannerIndex = 0;
  List<ServiceModel> _allServices = [];
  List<ServiceModel> _services = [];
  bool _isLoading = false;
  bool _isSearching = false;
  final ValueNotifier<int> _bannerIndexNotifier = ValueNotifier(0);
  ImageProvider? _profileImageProvider;
  String? _lastProfilePath;
  String? _selectedCategory;
  String? _currentLocation;
  java_timer.Timer? _debounce;
  java_timer.Timer? _statsTimer;
  java_timer.Timer? _heartbeatTimer;


  @override
  void initState() {
    super.initState();
    _services = ApiService.getCachedServices();
    _fetchServices();
    _searchController.addListener(_onSearchChanged);
    _refreshUserStats();
    
    final user = localStorageService.getUser();
    _currentLocation = user?.location;
    
    // Listen for global user updates (e.g., after rating) to refresh dashboard
    userUpdateNotifier.addListener(_handleGlobalUpdate);

    _initLocation();
    locationNotifier.addListener(_handleLocationUpdate);

    // Heartbeat every 2 minutes for online status
    _startHeartbeat();
  }

  void _startHeartbeat() {
    ApiService.pingStatus(); // Ping once immediately
    _heartbeatTimer = java_timer.Timer.periodic(const Duration(minutes: 2), (_) {
      ApiService.pingStatus();
    });
  }

  void _initLocation() {
    final user = localStorageService.getUser();
    if (locationNotifier.value == null && user?.location != null) {
      locationNotifier.value = user!.location;
    }
    _currentLocation = locationNotifier.value;
  }

  void _handleLocationUpdate() {
    if (mounted && locationNotifier.value != _currentLocation) {
      setState(() {
        _currentLocation = locationNotifier.value;
      });
      _fetchServices();
    }
  }

  Future<void> _fetchServices() async {
    if (_allServices.isEmpty) setState(() => _isLoading = true);
    try {
      final fetched = await ApiService.getServices();
      if (mounted) {
        setState(() {
          _allServices = fetched;
          _applyFilters();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    final query = _searchController.text.trim().toLowerCase();
    
    _services = _allServices.where((s) {
      // Category filter
      if (_selectedCategory != null) {
        if (s.category.toLowerCase() != _selectedCategory!.toLowerCase()) {
          return false;
        }
      }
      
      // Search query filter
      if (query.isNotEmpty) {
        return s.name.toLowerCase().contains(query) || 
               s.category.toLowerCase().contains(query);
      }
      
      return true;
    }).toList();
  }

  Future<void> _refreshUserStats() async {
    try {
      await ApiService.refreshUserData();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _statsTimer?.cancel();
    _heartbeatTimer?.cancel();
    userUpdateNotifier.removeListener(_handleGlobalUpdate);
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // Triggered by userUpdateNotifier or search
  Future<void> _handleGlobalUpdate() async {
    if (!mounted) return;
    await _fetchServices();
  }

  // Manual pull-to-refresh
  Future<void> _refreshData() async {
    await _handleGlobalUpdate();
    try {
      await ApiService.refreshUserData();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return 'Good Morning,';
    } else if (hour >= 12 && hour < 17) {
      return 'Good Afternoon,';
    } else if (hour >= 17 && hour < 21) {
      return 'Good Evening,';
    } else {
      return 'Good Night,';
    }
  }

  final List<String> _banners = [
    'assets/get_started.jpg',
    'assets/electrical_issue.jpg',
    'assets/cleaning.jpg',
  ];

  @override
  Widget build(BuildContext context) {
    var user = localStorageService.getUser();
    String firstName = user?.name.split(' ').first ?? 'Guest';
    
    // Update cached profile image provider if path changed
    if (user?.profileImagePath != _lastProfilePath) {
      _lastProfilePath = user?.profileImagePath;
      _profileImageProvider = ImageUtils.getImage(_lastProfilePath);
    }
    
    final bool isLaptop = Responsive.isLaptop(context);
    final bool isTablet = Responsive.isTablet(context);
    final int crossAxisCount = isLaptop ? 6 : (isTablet ? 4 : 3);
    final double carouselHeight = isLaptop ? 300.0 : (isTablet ? 220.0 : 160.0);

    return SafeArea(
      child: RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: _refreshData,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(context, user, firstName),
                    const SizedBox(height: 24),
                    if (user?.role.toLowerCase() == 'servicer')
                      _buildServicerDashboard(context, user)
                    else
                      _buildCustomerDashboard(context, isLaptop, crossAxisCount, carouselHeight, isTablet),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, UserModel? user, String firstName) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getGreeting(),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            Text(
              firstName,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
        const Spacer(),
        GestureDetector(
          onTap: () {
            final scaffoldState = Scaffold.maybeOf(context);
            if (scaffoldState != null && scaffoldState.hasDrawer) {
              scaffoldState.openDrawer();
            } else {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileView()));
            }
          },
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surface,
              border: Border.all(color: AppTheme.primary.withOpacity(0.1), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: _profileImageProvider != null
                ? Image(
                    image: _profileImageProvider!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, color: AppTheme.textSecondary, size: 28),
                  )
                : const Icon(Icons.person, color: AppTheme.textSecondary, size: 28),
          ),
        ),
      ],
    );
  }

  Widget _buildServicerDashboard(BuildContext context, UserModel? userOrigin) {
    return ValueListenableBuilder<int>(
      valueListenable: userUpdateNotifier,
      builder: (context, _, __) {
        final user = localStorageService.getUser() ?? userOrigin;
        final stats = user?.stats;

        if (stats == null) return const SizedBox.shrink();

        // Calculate Pending = Total Received - Accepted - Rejected
        final pendingCount = stats.requests;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Performance Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildStatCard(
                  'Pending', 
                  pendingCount.toString(), 
                  Icons.inbox, 
                  AppTheme.primary,
                  onTap: () {
                    bookingFilterNotifier.value = 'Pending';
                    widget.onTabSwitch?.call(1);
                  },
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  'Jobs Done', 
                  stats.accepted.toString(), 
                  Icons.check_circle, 
                  AppTheme.success,
                  onTap: () {
                    bookingFilterNotifier.value = 'Jobs Done';
                    widget.onTabSwitch?.call(1);
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildStatCard(
                  'Rejected', 
                  stats.rejected.toString(), 
                  Icons.cancel, 
                  AppTheme.error,
                  onTap: () {
                    bookingFilterNotifier.value = 'Rejected';
                    widget.onTabSwitch?.call(1);
                  },
                ),
                const SizedBox(width: 12),
                _buildStatCard('Rating', stats.rating.toStringAsFixed(1), Icons.star, Colors.amber),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileView())),
                  child: const Text('Manage Services'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildQuickAction(
              context,
              'Add New Service',
              'Expand your business by offering more services.',
              Icons.add_business_outlined,
              () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add Service feature coming soon!'))),
            ),
            const SizedBox(height: 12),
            _buildQuickAction(
              context,
              'View Analytics',
              'See detailed earnings and booking trends.',
              Icons.analytics_outlined,
              () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Analytics coming soon!'))),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 12),
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAction(BuildContext context, String title, String subtitle, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primary, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerDashboard(BuildContext context, bool isLaptop, int crossAxisCount, double carouselHeight, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: isLaptop ? 600 : double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search for services...',
              prefixIcon: const Icon(Icons.search, color: AppTheme.primary),
              suffixIcon: _searchController.text.isNotEmpty 
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 20),
                    onPressed: () {
                      _searchController.clear();
                    },
                  )
                : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: AppTheme.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(height: 32),
        CarouselSlider(
          items: _banners.map((path) {
            return Builder(
              builder: (BuildContext context) {
                return Container(
                  width: MediaQuery.of(context).size.width,
                  margin: const EdgeInsets.symmetric(horizontal: 5.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    image: DecorationImage(
                      image: AssetImage(path),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withOpacity(0.6),
                          Colors.transparent,
                        ],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    alignment: Alignment.bottomLeft,
                    child: const Text(
                      'Special Offer\n20% Off',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              },
            );
          }).toList(),
          options: CarouselOptions(
            height: carouselHeight,
            autoPlay: true,
            enlargeCenterPage: true,
            viewportFraction: isLaptop ? 0.6 : 0.8,
            onPageChanged: (index, reason) {
              _bannerIndexNotifier.value = index;
            },
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<int>(
          valueListenable: _bannerIndexNotifier,
          builder: (context, currentIndex, _) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _banners.asMap().entries.map((entry) {
                return Container(
                  width: 8.0,
                  height: 8.0,
                  margin: const EdgeInsets.symmetric(horizontal: 4.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.primary.withOpacity(currentIndex == entry.key ? 0.9 : 0.2),
                  ),
                );
              }).toList(),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 32, 0, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Categories',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextButton(
                onPressed: () {
                  if (widget.onTabSwitch != null) {
                    widget.onTabSwitch!(1);
                  } else {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesView()));
                  }
                },
                child: const Text('See All', style: TextStyle(color: AppTheme.primary)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: DummyData.categories.length + 1, // +1 for "All"
            itemBuilder: (context, index) {
              if (index == 0) {
                // "All" category
                final bool isSelected = _selectedCategory == null;
                return GestureDetector(
                  onTap: () async {
                    setState(() {
                      _selectedCategory = null;
                      _isSearching = false;
                    });
                    await _fetchServices();
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.primary : AppTheme.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: isSelected ? AppTheme.primary : AppTheme.divider),
                            boxShadow: isSelected ? [BoxShadow(color: AppTheme.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : null,
                          ),
                          child: Icon(Icons.apps, color: isSelected ? Colors.white : AppTheme.primary),
                        ),
                        const SizedBox(height: 8),
                        Text('All', style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? AppTheme.primary : AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                );
              }

              final cat = DummyData.categories[index - 1];
              final bool isSelected = _selectedCategory == cat['name'];
              
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedCategory = cat['name'];
                    _isSearching = false; 
                    _searchController.clear(); // Clear search when picking category
                    _applyFilters();
                  });
                  // Optionally refresh in background
                  _fetchServices();
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.primary : AppTheme.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: isSelected ? AppTheme.primary : AppTheme.divider),
                          boxShadow: isSelected ? [BoxShadow(color: AppTheme.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : null,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: Image.asset(
                            cat['icon']!,
                            fit: BoxFit.cover,
                            color: isSelected ? Colors.white : null,
                            colorBlendMode: isSelected ? BlendMode.srcIn : null,
                            errorBuilder: (context, error, stackTrace) => Icon(Icons.category, color: isSelected ? Colors.white : AppTheme.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        cat['name']!, 
                        style: TextStyle(
                          fontSize: 12, 
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? AppTheme.primary : AppTheme.textSecondary
                        )
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 32),
        Text(
          _selectedCategory != null 
              ? '$_selectedCategory Services' 
              : (_searchController.text.isNotEmpty ? 'Search Results' : 'Top Rated Services'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        _isLoading && _services.isEmpty
            ? const Center(child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(),
              ))
            : _services.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(48.0),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off_rounded, size: 48, color: AppTheme.textSecondary.withOpacity(0.5)),
                          const SizedBox(height: 16),
                          Text(
                            _selectedCategory != null 
                                ? 'No services found in $_selectedCategory.' 
                                : 'No services available at the moment.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  )
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isLaptop ? 3 : (isTablet ? 2 : 1),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 130,
                    ),
                    itemCount: _services.length,
                    itemBuilder: (context, index) => _buildServiceCard(context, _services[index]),
                  ),
      ],
    );
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = java_timer.Timer(const Duration(milliseconds: 500), () async {
      final query = _searchController.text.trim();
      if (query.isEmpty) {
        setState(() {
          _isSearching = false;
          _applyFilters();
        });
      } else {
        setState(() {
          _isSearching = true;
          _applyFilters();
        });
        // Optionally fetch more from server if needed
        try {
          final results = await ApiService.searchServices(query);
          if (mounted) {
            setState(() {
              // Merge results if unique or just update search context
              for (var s in results) {
                if (!_allServices.any((exists) => exists.id == s.id)) {
                  _allServices.add(s);
                }
              }
              _applyFilters();
            });
          }
        } catch (_) {}
      }
    });
  }

  Widget _buildServiceCard(BuildContext context, ServiceModel service) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ServiceDetailsScreen(service: service),
          ),
        );
        if (mounted) setState(() {});
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
              child: Container(
                width: 120,
                height: 130,
                decoration: BoxDecoration(
                  image: ImageUtils.getImage(service.imageUrl) != null
                      ? DecorationImage(
                          image: ImageUtils.getImage(service.imageUrl)!,
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: (service.imageUrl.isEmpty || ImageUtils.getImage(service.imageUrl) == null)
                  ? ImageUtils.getServicePlaceholder(service.category, size: 36)
                  : null,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      service.category,
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      service.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    const SizedBox(height: 8),
                    Text(
                      service.pricePerHour,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
