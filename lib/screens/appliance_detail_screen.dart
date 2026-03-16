import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/appliance_provider.dart';
import '../models/appliance.dart';
import 'add_edit_appliance_screen.dart';

class ApplianceDetailScreen extends StatelessWidget {
  final String applianceId;

  const ApplianceDetailScreen({
    super.key,
    required this.applianceId,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<ApplianceProvider>(
      builder: (context, provider, child) {
        final appliance = provider.getApplianceById(applianceId);

        if (appliance == null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Appliance Details'),
              backgroundColor: const Color(0xFF1565C0),
              foregroundColor: Colors.white,
            ),
            body: const Center(
              child: Text('Appliance not found'),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Appliance Details'),
            backgroundColor: const Color(0xFF1565C0),
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _editAppliance(context, appliance),
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => _confirmDelete(context, provider, appliance),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildWarrantyCardImage(appliance),
                const SizedBox(height: 24),
                _buildDetailSection('Appliance Name', appliance.name),
                _buildDetailSection('Type', appliance.type),
                if (appliance.brand.isNotEmpty)
                  _buildDetailSection('Brand', appliance.brand),
                if (appliance.model.isNotEmpty)
                  _buildDetailSection('Model', appliance.model),
                if (appliance.purchaseDate != null)
                  _buildDetailSection(
                    'Purchase Date',
                    DateFormat('MMM dd, yyyy').format(appliance.purchaseDate!),
                  ),
                if (appliance.warrantyEndDate != null) ...[
                  _buildDetailSection(
                    'Warranty End Date',
                    DateFormat('MMM dd, yyyy').format(appliance.warrantyEndDate!),
                  ),
                  _buildWarrantyStatus(appliance),
                ],
                const SizedBox(height: 24),
                _buildActionButtons(context, appliance),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWarrantyCardImage(Appliance appliance) {
    if (appliance.warrantyCardImagePath != null &&
        appliance.warrantyCardImagePath!.isNotEmpty) {
      final file = File(appliance.warrantyCardImagePath!);
      if (file.existsSync()) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Warranty Card',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                file,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
          ],
        );
      }
    }

    return Container(
      width: double.infinity,
      height: 150,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_not_supported,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 8),
          Text(
            'No warranty card image',
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailSection(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarrantyStatus(Appliance appliance) {
    final isValid = appliance.isWarrantyValid;
    final daysLeft = appliance.daysUntilWarrantyExpires;

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (isValid) {
      statusColor = Colors.green;
      statusIcon = Icons.verified;
      statusText = daysLeft! > 0
          ? 'Warranty valid - $daysLeft days remaining'
          : 'Warranty valid';
    } else {
      statusColor = Colors.red;
      statusIcon = Icons.warning;
      statusText = 'Warranty expired';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              statusText,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, Appliance appliance) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () => _editAppliance(context, appliance),
          icon: const Icon(Icons.edit),
          label: const Text('Edit Details'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1565C0),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ],
    );
  }

  void _editAppliance(BuildContext context, Appliance appliance) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditApplianceScreen(
          appliance: appliance,
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    ApplianceProvider provider,
    Appliance appliance,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Appliance'),
        content: Text(
          'Are you sure you want to delete "${appliance.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.deleteAppliance(appliance.id);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to dashboard
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
