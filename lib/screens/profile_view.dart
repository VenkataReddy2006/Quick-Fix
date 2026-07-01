import 'package:flutter/material.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import '../models/user_model.dart';
import 'login_screen.dart';
import '../services/api_service.dart';
import '../models/service_model.dart';
import '../utils/responsive.dart';
import '../utils/image_utils.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  UserModel? _user;

  @override
  void initState() {
    super.initState();
    _user = localStorageService.getUser();
    _refreshProfile();
  }

  Future<void> _refreshProfile() async {
    if (_user == null) return;
    try {
      final updatedUser = await ApiService.getUserProfile(_user!.id);
      await localStorageService.saveUser(updatedUser);
      if (mounted) {
        setState(() {
          _user = updatedUser;
        });
        userUpdateNotifier.value++; // Trigger reactive UI update
      }
    } catch (e) {
      debugPrint('Error refreshing profile: $e');
    }
  }

  void _logout(BuildContext context) async {
    await localStorageService.clearUser();
    locationNotifier.value = null; // Clear location on logout
    if (!context.mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Successfully logged out'),
        backgroundColor: AppTheme.primary,
        duration: Duration(seconds: 2),
      ),
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _confirmDeleteService(String serviceId, String serviceName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Service?'),
        content: Text('Are you sure you want to remove "$serviceName"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await ApiService.deleteService(serviceId);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Service deleted successfully')),
                  );
                  setState(() {});
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final name = user?.name ?? "Guest User";
    final email = user?.email ?? "guest@quickfix.com";
    final role = user?.role ?? "Customer";
    final imagePath = user?.profileImagePath;
    
    final bool isLaptop = Responsive.isLaptop(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Profile', style: Theme.of(context).textTheme.titleLarge),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: isLaptop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 1,
                      child: Column(
                        children: [
                          _buildHeader(context, imagePath, name, email, role, user),
                          const SizedBox(height: 32),
                          CustomButton(
                            text: 'Log Out',
                            isOutlined: true,
                            icon: const Icon(Icons.logout, color: AppTheme.primary),
                            onPressed: () => _logout(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 48),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (role.toLowerCase() == 'servicer') ...[
                            const SizedBox(height: 32),
                            _buildMyServices(context, user),
                          ],
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _buildHeader(context, imagePath, name, email, role, user),
                    const SizedBox(height: 48),
                    if (role.toLowerCase() == 'servicer') ...[
                      const SizedBox(height: 32),
                      _buildMyServices(context, user),
                    ],
                    const SizedBox(height: 80),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String? imagePath, String name, String email, String role, UserModel? user) {
    final phone = user?.phone;
    return Column(
      children: [
        const SizedBox(height: 20),
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surface,
              border: Border.all(color: AppTheme.primary, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                )
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: (imagePath != null && ImageUtils.getImage(imagePath) != null)
                ? Image(
                    image: ImageUtils.getImage(imagePath)!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, size: 60, color: AppTheme.textSecondary),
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
                : const Icon(Icons.person, size: 60, color: AppTheme.textSecondary),
          ),
        ),
        const SizedBox(height: 24),
        Text(name, style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(email, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.textSecondary), textAlign: TextAlign.center),
        if (phone != null && phone.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            phone,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 8),
        _buildRoleAndServices(role, user),
        const SizedBox(height: 24),
        _buildStatsSection(user),
      ],
    );
  }

  Widget _buildStatsSection(UserModel? userOrigin) {
    return ValueListenableBuilder<int>(
      valueListenable: userUpdateNotifier,
      builder: (context, _, __) {
        final user = localStorageService.getUser() ?? userOrigin;
        final stats = user?.stats;

        if (stats == null) return const SizedBox.shrink();
        final bool isProvider = user?.role.toLowerCase() == 'servicer';

        // Calculate Pending = Total Received - Accepted - Rejected
        final pendingCount = stats.requests;

        return Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: isProvider
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatCard('Pending', pendingCount.toString(), Icons.inbox_outlined),
                    _buildStatCard('Accepted', stats.accepted.toString(), Icons.check_circle_outline),
                    _buildStatCard('Rejected', stats.rejected.toString(), Icons.cancel_outlined),
                    _buildStatCard('Rating', stats.rating.toStringAsFixed(1), Icons.star_outline, color: Colors.amber),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildStatCard('Services Taken', stats.servicesTaken.toString(), Icons.assignment_turned_in_outlined),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, {Color? color}) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 24, color: color ?? AppTheme.textSecondary),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRoleAndServices(String role, UserModel? user) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(role, style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
        ),
        if (role.toLowerCase() == 'servicer') ...[
          const SizedBox(height: 12),
          FutureBuilder<List<ServiceModel>>(
            future: ApiService.getServicesByProvider(user?.id ?? ''),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2));
              }
              if (snapshot.hasError) return const Icon(Icons.error_outline, size: 14, color: AppTheme.error);
              if (!snapshot.hasData || snapshot.data!.isEmpty) return const SizedBox.shrink();
              final categories = snapshot.data!.map((s) => s.category).toSet().toList();
              return Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: categories.map((cat) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: Text(cat, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                )).toList(),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildMyServices(BuildContext context, UserModel? user) {
    final bool isLaptop = Responsive.isLaptop(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('My Services', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            TextButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add Service feature coming soon!'))),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add New'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<ServiceModel>>(
          future: ApiService.getServicesByProvider(user?.id ?? ''),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (snapshot.hasError) return const Text('Error loading services', style: TextStyle(color: AppTheme.error));
            final services = snapshot.data ?? [];
            if (services.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(32),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.divider),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.work_outline, size: 48, color: AppTheme.textSecondary),
                    SizedBox(height: 16),
                    Text('No services published yet.', style: TextStyle(color: AppTheme.textSecondary)),
                  ],
                ),
              );
            }
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: services.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isLaptop ? 2 : 1,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                mainAxisExtent: 100,
              ),
              itemBuilder: (context, index) {
                final s = services[index];
                return Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {},
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            children: [
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  image: DecorationImage(
                                    image: AssetImage(s.imageUrl),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      s.name,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primary.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        s.category,
                                        style: const TextStyle(color: AppTheme.primary, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 20, color: AppTheme.textSecondary),
                                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Edit coming soon!'))),
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20, color: AppTheme.error),
                                    onPressed: () => _confirmDeleteService(s.id, s.name),
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
