import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/appliance_provider.dart';
import '../models/appliance.dart';

class AddEditApplianceScreen extends StatefulWidget {
  final Appliance? appliance;
  final String? initialType;

  const AddEditApplianceScreen({
    super.key,
    this.appliance,
    this.initialType,
  });

  @override
  State<AddEditApplianceScreen> createState() => _AddEditApplianceScreenState();
}

class _AddEditApplianceScreenState extends State<AddEditApplianceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  
  String _selectedType = 'Home Appliance';
  DateTime? _purchaseDate;
  DateTime? _warrantyEndDate;
  String? _warrantyCardImagePath;
  bool _isLoading = false;

  final List<String> _applianceTypes = [
    'Home Appliance',
    'TV',
    'Refrigerator',
    'Laptop',
    'Washing Machine',
    'Microwave',
    'Air Conditioner',
    'Fan',
    'Speaker',
    'Mobile Phone',
    'Tablet',
    'Printer',
    'Router',
    'Camera',
    'Other',
  ];

  bool get isEditing => widget.appliance != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.appliance!.name;
      _brandController.text = widget.appliance!.brand;
      _modelController.text = widget.appliance!.model;
      _selectedType = widget.appliance!.type;
      _purchaseDate = widget.appliance!.purchaseDate;
      _warrantyEndDate = widget.appliance!.warrantyEndDate;
      _warrantyCardImagePath = widget.appliance!.warrantyCardImagePath;
    } else if (widget.initialType != null) {
      _selectedType = widget.initialType!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Appliance' : 'Add Appliance'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildWarrantyCardSection(),
              const SizedBox(height: 24),
              _buildNameField(),
              const SizedBox(height: 16),
              _buildTypeDropdown(),
              const SizedBox(height: 16),
              _buildBrandField(),
              const SizedBox(height: 16),
              _buildModelField(),
              const SizedBox(height: 16),
              _buildPurchaseDatePicker(),
              const SizedBox(height: 16),
              _buildWarrantyEndDatePicker(),
              const SizedBox(height: 32),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWarrantyCardSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Warranty Card',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        if (_warrantyCardImagePath != null && _warrantyCardImagePath!.isNotEmpty)
          _buildExistingImage()
        else
          _buildImagePlaceholder(),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Gallery'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExistingImage() {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(_warrantyCardImagePath!),
            width: double.infinity,
            height: 200,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: CircleAvatar(
            backgroundColor: Colors.red,
            radius: 16,
            child: IconButton(
              icon: const Icon(Icons.close, size: 16),
              color: Colors.white,
              onPressed: () {
                setState(() {
                  _warrantyCardImagePath = null;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 150,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_a_photo,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 8),
          Text(
            'Tap to add warranty card image',
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      decoration: const InputDecoration(
        labelText: 'Appliance Name *',
        hintText: 'e.g., Living Room TV',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.devices),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter a name';
        }
        return null;
      },
    );
  }

  Widget _buildTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedType,
      decoration: const InputDecoration(
        labelText: 'Appliance Type',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.category),
      ),
      items: _applianceTypes.map((type) {
        return DropdownMenuItem(
          value: type,
          child: Text(type),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _selectedType = value;
          });
        }
      },
    );
  }

  Widget _buildBrandField() {
    return TextFormField(
      controller: _brandController,
      decoration: const InputDecoration(
        labelText: 'Brand',
        hintText: 'e.g., Samsung',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.business),
      ),
    );
  }

  Widget _buildModelField() {
    return TextFormField(
      controller: _modelController,
      decoration: const InputDecoration(
        labelText: 'Model',
        hintText: 'e.g., UA55TU8000',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.tag),
      ),
    );
  }

  Widget _buildPurchaseDatePicker() {
    return InkWell(
      onTap: () => _selectDate(true),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Purchase Date',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.calendar_today),
        ),
        child: Text(
          _purchaseDate != null
              ? DateFormat('MMM dd, yyyy').format(_purchaseDate!)
              : 'Select date',
          style: TextStyle(
            color: _purchaseDate != null ? Colors.black : Colors.grey[600],
          ),
        ),
      ),
    );
  }

  Widget _buildWarrantyEndDatePicker() {
    return InkWell(
      onTap: () => _selectDate(false),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Warranty End Date',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.event),
        ),
        child: Text(
          _warrantyEndDate != null
              ? DateFormat('MMM dd, yyyy').format(_warrantyEndDate!)
              : 'Select date',
          style: TextStyle(
            color: _warrantyEndDate != null ? Colors.black : Colors.grey[600],
          ),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _saveAppliance,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF00BFA5),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      child: _isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(
              isEditing ? 'Update Appliance' : 'Save Appliance',
              style: const TextStyle(fontSize: 16),
            ),
    );
  }

  Future<void> _selectDate(bool isPurchaseDate) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    DateTime initialDate;
    DateTime firstDate;
    DateTime lastDate;

    if (isPurchaseDate) {
      // Purchase date: cannot be in the future
      initialDate = _purchaseDate ?? today;
      firstDate = DateTime(2000);
      lastDate = today; // Cannot select future dates
    } else {
      // Warranty end date: cannot precede purchase date
      initialDate = _warrantyEndDate ?? 
          (_purchaseDate != null 
              ? _purchaseDate!.add(const Duration(days: 365))
              : today.add(const Duration(days: 365)));
      firstDate = _purchaseDate ?? DateTime(2000); // Cannot be before purchase date
      lastDate = DateTime(2100);
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (picked != null) {
      setState(() {
        if (isPurchaseDate) {
          _purchaseDate = picked;
          // If warranty end date is now before the new purchase date, clear it
          if (_warrantyEndDate != null && _warrantyEndDate!.isBefore(picked)) {
            _warrantyEndDate = null;
          }
        } else {
          _warrantyEndDate = picked;
        }
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Save image to app documents directory
        final directory = await getApplicationDocumentsDirectory();
        final fileName = '${const Uuid().v4()}.jpg';
        final savedPath = '${directory.path}/$fileName';
        
        await File(pickedFile.path).copy(savedPath);
        
        setState(() {
          _warrantyCardImagePath = savedPath;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<void> _saveAppliance() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final provider = context.read<ApplianceProvider>();

      if (isEditing) {
        final updated = widget.appliance!.copyWith(
          name: _nameController.text.trim(),
          type: _selectedType,
          brand: _brandController.text.trim(),
          model: _modelController.text.trim(),
          purchaseDate: _purchaseDate,
          warrantyEndDate: _warrantyEndDate,
          warrantyCardImagePath: _warrantyCardImagePath,
          updatedAt: DateTime.now(),
        );
        await provider.updateAppliance(updated);
      } else {
        await provider.addAppliance(
          name: _nameController.text.trim(),
          type: _selectedType,
          brand: _brandController.text.trim(),
          model: _modelController.text.trim(),
          purchaseDate: _purchaseDate,
          warrantyEndDate: _warrantyEndDate,
          warrantyCardImagePath: _warrantyCardImagePath,
        );
      }

      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving appliance: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
