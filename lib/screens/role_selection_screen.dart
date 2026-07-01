import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../main.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import 'home_screen.dart';
import 'service_provider_setup_screen.dart';
import '../services/api_service.dart';

class RoleSelectionScreen extends StatefulWidget {
  final String name;
  final String email;
  final String phone;
  final String password;
  final String? profileImagePath;

  const RoleSelectionScreen({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    this.profileImagePath,
  });

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _selectedRole;
  bool _isLoading = false;


  void _completeSignup() async {
    if (_selectedRole == null) return;

    setState(() => _isLoading = true);
    
    try {
      String? base64Image = widget.profileImagePath;
      if (widget.profileImagePath != null && !widget.profileImagePath!.startsWith('assets/')) {
        final xFile = XFile(widget.profileImagePath!);
        final bytes = await xFile.readAsBytes();
        base64Image = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      }

      final responseData = await ApiService.registerUser(
        widget.name,
        widget.email.trim(),
        widget.password,
        _selectedRole!,
        widget.phone,
        profileImagePath: base64Image,
        location: null,
      );

      final token = responseData['token'] as String;
      final newUser = responseData['user'] as UserModel;

      await localStorageService.setToken(token);
      
      // Recover location from ghost persistence if backend is empty
      var finalUser = newUser;
      if (finalUser.location == null || finalUser.location!.isEmpty) {
        final ghostLoc = localStorageService.getPersistentLocation(finalUser.email);
        if (ghostLoc != null) {
          finalUser = finalUser.copyWith(location: ghostLoc);
        }
      }

      await localStorageService.saveUser(finalUser);
      locationNotifier.value = finalUser.location;

      if (!mounted) return;
      
      if (_selectedRole?.toLowerCase() == 'servicer') {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const ServiceProviderSetupScreen()),
          (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      String errorMessage = e.toString();
      if (errorMessage.startsWith('Exception: ')) {
        errorMessage = errorMessage.replaceFirst('Exception: ', '');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primary.withOpacity(0.05),
              AppTheme.background,
              AppTheme.background,
              AppTheme.accent.withOpacity(0.05),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                IconButton(
                  alignment: Alignment.centerLeft,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: 32),
                Text(
                  'Join Quick-Fix',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontSize: 34,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Choose how you want to use the platform. You can change this later in settings.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 48),
                _buildRoleCard(
                  title: 'Customer',
                  description: 'Find and book the best local service providers in seconds.',
                  icon: Icons.person_search_outlined,
                  roleValue: 'Customer',
                ),
                const SizedBox(height: 24),
                _buildRoleCard(
                  title: 'Service Provider',
                  description: 'Grow your business by reaching customers in your area.',
                  icon: Icons.business_center_outlined,
                  roleValue: 'Servicer',
                ),
                const SizedBox(height: 32),
                CustomButton(
                  text: 'Complete Sign Up',
                  isLoading: _isLoading,
                  onPressed: _selectedRole != null ? _completeSignup : null,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String description,
    required IconData icon,
    required String roleValue,
  }) {
    final isSelected = _selectedRole == roleValue;

    return GestureDetector(
      onTap: () {
        setState(() => _selectedRole = roleValue);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary.withOpacity(0.08) : AppTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.divider,
            width: isSelected ? 2.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? AppTheme.primary.withOpacity(0.12) : Colors.black.withOpacity(0.03),
              blurRadius: 20,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : AppTheme.background,
                borderRadius: BorderRadius.circular(18),
                boxShadow: isSelected ? [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ] : null,
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                size: 30,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.primary,
                size: 28,
              ),
          ],
        ),
      ),
    );
  }
}
