import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../models/service_model.dart';
import '../main.dart';
import '../services/api_service.dart';
import 'home_screen.dart';

class ServiceProviderSetupScreen extends StatefulWidget {
  const ServiceProviderSetupScreen({super.key});

  @override
  State<ServiceProviderSetupScreen> createState() => _ServiceProviderSetupScreenState();
}

class _ServiceProviderSetupScreenState extends State<ServiceProviderSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _serviceNameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedCategory;
  String? _selectedLocation;
  bool _isLoading = false;
  

  @override
  void initState() {
    super.initState();
    final user = localStorageService.getUser();
    _selectedLocation = user?.location;
  }
  

  final List<Map<String, String>> _categories = DummyData.categories;


  void _completeSetup() async {
    if (_formKey.currentState!.validate() && _selectedCategory != null) {
      setState(() => _isLoading = true);

      final user = localStorageService.getUser();
      final providerName = user?.name ?? 'Unknown Provider';

      String imageUrl = ' '; // Use a space to satisfy old backend validation if needed

      final newService = ServiceModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _serviceNameController.text.trim(),
        providerName: providerName,
        providerId: user?.id ?? '',
        location: _selectedLocation,
        category: _selectedCategory!,
        rating: 0.0,
        reviews: 0,
        pricePerHour: _priceController.text.trim(),
        description: _descriptionController.text.trim(),
        imageUrl: imageUrl,
        providerPhone: user?.phone,
      );

      try {
        await ApiService.addService(newService);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to publish: $e')),
        );
        setState(() => _isLoading = false);
        return;
      }

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } else if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Setup Your Service'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'What service will you provide?',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Fill in these details so customers can find and book you.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 32),
                const SizedBox(height: 32),
                CustomTextField(
                  hintText: 'Service Title (e.g. Fixing Leaky Pipes)',
                  controller: _serviceNameController,
                  prefixIcon: Icons.work_outline,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Enter a title';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.category, color: AppTheme.textSecondary),
                    filled: true,
                    fillColor: AppTheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  hint: const Text('Select Category'),
                  value: _selectedCategory,
                  items: _categories.map((cat) {
                    return DropdownMenuItem<String>(
                      value: cat['name'],
                      child: Text(cat['name']!),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  hintText: 'Price per Hour (e.g. \$40/hr)',
                  controller: _priceController,
                  prefixIcon: Icons.attach_money,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Enter your price';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  hintText: 'Description',
                  controller: _descriptionController,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Enter a short description';
                    return null;
                  },
                ),
                const SizedBox(height: 48),
                CustomButton(
                  text: 'Publish Profile',
                  isLoading: _isLoading,
                  onPressed: _completeSetup,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
