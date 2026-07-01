import 'dart:async';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import 'dashboard_view.dart';
import 'categories_view.dart';
import 'bookings_view.dart';
import 'conversations_screen.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';
import '../utils/image_utils.dart';
import '../services/api_service.dart';
import 'profile_view.dart';
import 'login_screen.dart';
import '../utils/responsive.dart';
import '../utils/location_data.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<CurvedNavigationBarState> _bottomNavigationKey = GlobalKey();
  Timer? _heartbeatTimer;

  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    final user = localStorageService.getUser();
    if (user?.role.toLowerCase() == 'servicer') {
      _pages = [
        DashboardView(onTabSwitch: (index) {
          setState(() => _currentIndex = index);
          _bottomNavigationKey.currentState?.setPage(index);
        }),
        const BookingsView(),
        const ConversationsScreen(),
      ];
    } else {
      _pages = [
        DashboardView(onTabSwitch: (index) {
          setState(() => _currentIndex = index);
          _bottomNavigationKey.currentState?.setPage(index);
        }),
        const CategoriesView(),
        const BookingsView(),
        const ConversationsScreen(),
      ];
    }
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    super.dispose();
  }

  void _forceLogout(String reason) async {
    debugPrint('Force logout: $reason');
    _heartbeatTimer?.cancel();
    await localStorageService.clearUser();
    locationNotifier.value = null; // Clear location on logout
    
    if (!mounted) return;
    
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Successfully logged out'),
        backgroundColor: AppTheme.primary,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isLaptop = Responsive.isLaptop(context);

    final user = localStorageService.getUser();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: Drawer(
        child: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: AppTheme.primary),
              currentAccountPicture: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: (user?.profileImagePath != null && ImageUtils.getImage(user?.profileImagePath) != null)
                    ? Image(
                        image: ImageUtils.getImage(user?.profileImagePath)!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, color: AppTheme.primary, size: 40),
                        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                          if (wasSynchronouslyLoaded) return child;
                          return AnimatedOpacity(
                            opacity: frame == null ? 0 : 1,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                            child: child,
                          );
                        },
                      )
                    : const Icon(Icons.person, color: AppTheme.primary, size: 40),
              ),
              accountName: Text(user?.name ?? 'Guest', style: const TextStyle(fontWeight: FontWeight.bold)),
              accountEmail: Text(user?.email ?? 'guest@quickfix.com'),
              onDetailsPressed: () {
                 Navigator.pop(context); // close drawer
                 Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_outline, color: AppTheme.primary),
              title: const Text('View Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: AppTheme.primary),
              title: const Text('Edit Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.location_on_outlined, color: AppTheme.primary),
              title: const Text('Saved Addresses'),
              onTap: () {
                 Navigator.pop(context);
                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved Addresses feature coming soon!')));
              },
            ),
            const Divider(),
            _buildHierarchicalLocation(context, user),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.settings_outlined, color: AppTheme.primary),
              title: const Text('Settings'),
              onTap: () {
                 Navigator.pop(context);
                 Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
              },
            ),
            const SizedBox(height: 100), // Gap before logout
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: AppTheme.error),
              title: const Text('Log Out', style: TextStyle(color: AppTheme.error)),
              onTap: () => _forceLogout('Logging out from drawer'),
            ),
            const SizedBox(height: 20),
          ],
        ),
        ),
      ),
      body: Row(
        children: [
          if (isLaptop)
            NavigationRail(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              labelType: NavigationRailLabelType.all,
              backgroundColor: AppTheme.surface,
              selectedIconTheme: const IconThemeData(color: AppTheme.primary),
              unselectedIconTheme: const IconThemeData(color: AppTheme.textSecondary),
              destinations: _pages.length == 3
                  ? const [
                      NavigationRailDestination(
                        icon: Icon(Icons.home_rounded),
                        label: Text('Home'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.calendar_month_rounded),
                        label: Text('Bookings'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.chat_bubble_rounded),
                        label: Text('Messages'),
                      ),
                    ]
                  : const [
                      NavigationRailDestination(
                        icon: Icon(Icons.home_rounded),
                        label: Text('Home'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.category_rounded),
                        label: Text('Categories'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.calendar_month_rounded),
                        label: Text('Bookings'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.chat_bubble_rounded),
                        label: Text('Messages'),
                      ),
                    ],
            ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: _pages,
            ),
          ),
        ],
      ),
      bottomNavigationBar: isLaptop 
        ? null 
        : CurvedNavigationBar(
            key: _bottomNavigationKey,
            index: _currentIndex,
            height: 60.0,
            items: _pages.length == 3 
              ? const <Widget>[
                  Icon(Icons.home_rounded, size: 28, color: Colors.white),
                  Icon(Icons.calendar_month_rounded, size: 28, color: Colors.white),
                  Icon(Icons.chat_bubble_rounded, size: 28, color: Colors.white),
                ]
              : const <Widget>[
                  Icon(Icons.home_rounded, size: 28, color: Colors.white),
                  Icon(Icons.category_rounded, size: 28, color: Colors.white),
                  Icon(Icons.calendar_month_rounded, size: 28, color: Colors.white),
                  Icon(Icons.chat_bubble_rounded, size: 28, color: Colors.white),
                ],
            color: AppTheme.primary,
            buttonBackgroundColor: AppTheme.accent,
            backgroundColor: Colors.transparent,
            animationCurve: Curves.easeInOut,
            animationDuration: const Duration(milliseconds: 400),
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            letIndexChange: (index) => true,
          ),
    );
  }

  Widget _buildHierarchicalLocation(BuildContext context, user) {
    return ValueListenableBuilder<String?>(
      valueListenable: locationNotifier,
      builder: (context, currentLoc, _) {
        final locMap = LocationData.parseLocation(currentLoc);
        String selectedCountry = locMap['country']!;
        String selectedState = locMap['state']!;
        String selectedDistrict = locMap['district']!;
        String selectedVillage = locMap['village']!;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: ExpansionTile(
            initiallyExpanded: true,
            collapsedIconColor: Colors.white,
            iconColor: Colors.white,
            leading: const Icon(Icons.location_on, color: Colors.white),
            title: const Text('Your Location', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            subtitle: Text(selectedVillage, style: const TextStyle(fontSize: 12, color: Colors.white70)),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  children: [
                    _buildLocationDropdown(
                      label: 'Country',
                      value: selectedCountry,
                      items: LocationData.getCountries(),
                      onChanged: (val) => _updateLocation(user, val!, selectedState, selectedDistrict, selectedVillage),
                    ),
                    _buildLocationDropdown(
                      label: 'State',
                      value: selectedState,
                      items: LocationData.getStates(selectedCountry),
                      onChanged: (val) => _updateLocation(user, selectedCountry, val!, selectedDistrict, selectedVillage),
                    ),
                    _buildLocationDropdown(
                      label: 'District',
                      value: selectedDistrict,
                      items: LocationData.getDistricts(selectedCountry, selectedState),
                      onChanged: (val) => _updateLocation(user, selectedCountry, selectedState, val!, selectedVillage),
                    ),
                    _buildLocationDropdown(
                      label: 'Village',
                      value: selectedVillage,
                      items: LocationData.getVillages(selectedCountry, selectedState, selectedDistrict),
                      onChanged: (val) => _updateLocation(user, selectedCountry, selectedState, selectedDistrict, val!),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLocationDropdown({
    required String label,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    // Ensure the current value is in the items list to avoid errors
    if (!items.contains(value)) {
      if (items.isNotEmpty) {
        // This handles cascading selection resets
        WidgetsBinding.instance.addPostFrameCallback((_) => onChanged(items.first));
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          SizedBox(width: 70, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70))),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white24),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: items.contains(value) ? value : (items.isNotEmpty ? items.first : null),
                  isExpanded: true,
                  dropdownColor: AppTheme.primaryDark,
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                  style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500),
                  items: items.map((item) {
                    return DropdownMenuItem(
                      value: item, 
                      child: Text(item, style: const TextStyle(color: Colors.white)),
                    );
                  }).toList(),
                  onChanged: onChanged,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _updateLocation(user, String c, String s, String d, String v) async {
    final newLoc = LocationData.formatLocation(c, s, d, v);
    if (newLoc == locationNotifier.value) return;

    try {
      locationNotifier.value = newLoc;
      final updatedUser = user!.copyWith(location: newLoc);
      await localStorageService.saveUser(updatedUser);
      
      try {
        await ApiService.updateUser(updatedUser);
      } catch (e) {
        debugPrint('Cloud sync failed: $e');
      }
    } catch (e) {
      debugPrint('Error saving location: $e');
    }
  }
}

