import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/appliance_provider.dart';
import '../models/appliance.dart';
import 'camera_detection_screen.dart';
import 'appliance_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ApplianceProvider>().loadAppliances();
      context.read<ApplianceProvider>().loadSearchHistory();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'YINI',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 2,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search appliances...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.7)),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white),
                        onPressed: () {
                          _searchController.clear();
                          context.read<ApplianceProvider>().clearSearch();
                          setState(() {
                            _isSearching = false;
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white.withOpacity(0.2),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (value) {
                if (value.isNotEmpty) {
                  context.read<ApplianceProvider>().search(value);
                  setState(() {
                    _isSearching = true;
                  });
                } else {
                  context.read<ApplianceProvider>().clearSearch();
                  setState(() {
                    _isSearching = false;
                  });
                }
              },
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) {
                  context.read<ApplianceProvider>().addToSearchHistory(value.trim());
                }
              },
            ),
          ),
        ),
      ),
      body: Consumer<ApplianceProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // Show search results if searching
          if (_isSearching && provider.currentQuery.isNotEmpty) {
            return _buildSearchResults(provider);
          }

          // Show search history when not searching but has history
          if (!_isSearching && provider.searchHistory.isNotEmpty && provider.appliances.isNotEmpty) {
            return _buildSearchHistoryView(provider);
          }

          // Show appliances list
          if (provider.appliances.isEmpty) {
            return _buildEmptyState();
          }

          return _buildApplianceList(provider.appliances);
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openCamera(context),
        backgroundColor: const Color(0xFF00BFA5),
        child: const Icon(
          Icons.camera_alt,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSearchResults(ApplianceProvider provider) {
    if (provider.searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No results found for "${provider.currentQuery}"',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return _buildApplianceList(provider.searchResults);
  }

  Widget _buildSearchHistoryView(ApplianceProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search History Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Searches',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  provider.clearSearchHistory();
                },
                child: const Text('Clear All'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: provider.searchHistory.map((query) {
              return InkWell(
                onTap: () {
                  _searchController.text = query;
                  provider.search(query);
                  setState(() {
                    _isSearching = true;
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: Chip(
                  label: Text(query),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  onDeleted: () {
                    provider.removeFromSearchHistory(query);
                  },
                  backgroundColor: Colors.grey[200],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          const Text(
            'All Appliances',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildApplianceList(provider.appliances),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.home_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              'No Appliances Yet',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tap the camera button to detect and add your first home appliance',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _openCamera(context),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Add Appliance'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00BFA5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplianceList(List<Appliance> appliances) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appliances.length,
      itemBuilder: (context, index) {
        final appliance = appliances[index];
        return _buildApplianceCard(appliance);
      },
    );
  }

  Widget _buildApplianceCard(Appliance appliance) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _openApplianceDetail(appliance),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _buildApplianceImage(appliance),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appliance.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1565C0).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        appliance.type,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF1565C0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (appliance.brand.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${appliance.brand} ${appliance.model}'.trim(),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                    if (appliance.warrantyEndDate != null) ...[
                      const SizedBox(height: 4),
                      _buildWarrantyStatus(appliance),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildApplianceImage(Appliance appliance) {
    if (appliance.warrantyCardImagePath != null &&
        appliance.warrantyCardImagePath!.isNotEmpty) {
      final file = File(appliance.warrantyCardImagePath!);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            file,
            width: 70,
            height: 70,
            fit: BoxFit.cover,
          ),
        );
      }
    }
    return Container(
      width: 70,
      height: 70,
      decoration: BoxDecoration(
        color: const Color(0xFF1565C0).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        _getApplianceIcon(appliance.type),
        size: 32,
        color: const Color(0xFF1565C0),
      ),
    );
  }

  Widget _buildWarrantyStatus(Appliance appliance) {
    final isValid = appliance.isWarrantyValid;
    final daysLeft = appliance.daysUntilWarrantyExpires;

    Color statusColor;
    String statusText;

    if (isValid) {
      statusColor = Colors.green;
      statusText = daysLeft! > 30
          ? 'Warranty: ${daysLeft} days left'
          : 'Warranty: $daysLeft days left';
    } else {
      statusColor = Colors.red;
      statusText = 'Warranty Expired';
    }

    return Row(
      children: [
        Icon(
          isValid ? Icons.verified : Icons.warning,
          size: 14,
          color: statusColor,
        ),
        const SizedBox(width: 4),
        Text(
          statusText,
          style: TextStyle(
            fontSize: 12,
            color: statusColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  IconData _getApplianceIcon(String type) {
    switch (type.toLowerCase()) {
      case 'tv':
      case 'television':
        return Icons.tv;
      case 'refrigerator':
      case 'fridge':
        return Icons.kitchen;
      case 'laptop':
      case 'computer':
        return Icons.laptop;
      case 'washing machine':
        return Icons.local_laundry_service;
      case 'microwave':
        return Icons.microwave;
      case 'ac':
      case 'air conditioner':
        return Icons.ac_unit;
      case 'phone':
      case 'mobile':
        return Icons.phone_android;
      default:
        return Icons.home;
    }
  }

  void _openCamera(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CameraDetectionScreen(),
      ),
    );
  }

  void _openApplianceDetail(Appliance appliance) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ApplianceDetailScreen(applianceId: appliance.id),
      ),
    );
  }
}
