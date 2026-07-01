import 'package:flutter/material.dart';
import '../models/service_model.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import 'service_details_screen.dart';
import '../services/api_service.dart';
import '../utils/responsive.dart';
import '../utils/image_utils.dart';

class CategoriesView extends StatefulWidget {
  const CategoriesView({super.key});

  @override
  State<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<CategoriesView> {
  int _selectedIndex = 0;
  List<ServiceModel> _services = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _services = ApiService.getCachedServices();
    _fetchServices();
    locationNotifier.addListener(_fetchServices);
  }

  @override
  void dispose() {
    locationNotifier.removeListener(_fetchServices);
    super.dispose();
  }

  Future<void> _fetchServices() async {
    if (_services.isEmpty) setState(() => _isLoading = true);
    try {
      final fetched = await ApiService.getServices();
      if (mounted) {
        setState(() {
          _services = fetched;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshData() async {
    await _fetchServices();
  }

  @override
  Widget build(BuildContext context) {
    final categories = DummyData.categories;
    final selectedCategoryName = categories[_selectedIndex]['name'];
    final bool isLaptop = Responsive.isLaptop(context);
    final bool isTablet = Responsive.isTablet(context);
    final int gridCrossAxisCount = isLaptop ? 3 : (isTablet ? 2 : 1);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Text(
                'Explore by Category',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          Expanded(
            child: Row(
              children: [
                Container(
                  width: isLaptop ? 150 : 110,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border(
                      right: BorderSide(color: Theme.of(context).dividerColor, width: 1),
                    ),
                  ),
                  child: ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final isSelected = _selectedIndex == index;
                      final cat = categories[index];
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedIndex = index;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.primary.withOpacity(0.1) : Colors.transparent,
                            border: Border(
                              left: BorderSide(
                                color: isSelected ? AppTheme.primary : Colors.transparent,
                                width: 4,
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: isLaptop ? 60 : 50,
                                  height: isLaptop ? 60 : 50,
                                  decoration: BoxDecoration(
                                    image: DecorationImage(
                                      image: ImageUtils.getImage(cat['icon']) ?? const AssetImage('assets/ac_repair.jpg'),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                cat['name']!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: isLaptop ? 14 : 12,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: _isLoading && _services.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : RefreshIndicator(
                            color: AppTheme.primary,
                            onRefresh: _refreshData,
                            child: _buildServiceContent(selectedCategoryName ?? '', gridCrossAxisCount),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildServiceContent(String selectedCategoryName, int gridCrossAxisCount) {
    final filteredServices = _services.where((s) => s.category == selectedCategoryName).toList();

    if (filteredServices.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 100),
          Center(child: Text('No services found in this category.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13))),
        ],
      );
    }

    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: gridCrossAxisCount,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        mainAxisExtent: 220,
      ),
      itemCount: filteredServices.length,
      itemBuilder: (context, index) {
        final service = filteredServices[index];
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
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Container(
                    height: 120,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      image: ImageUtils.getImage(service.imageUrl) != null
                          ? DecorationImage(
                              image: ImageUtils.getImage(service.imageUrl)!,
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: (service.imageUrl.isEmpty || ImageUtils.getImage(service.imageUrl) == null)
                        ? ImageUtils.getServicePlaceholder(service.category, size: 40)
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        service.pricePerHour,
                        style: const TextStyle(fontWeight: FontWeight.w700,
                            color: AppTheme.primaryDark,
                            fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
