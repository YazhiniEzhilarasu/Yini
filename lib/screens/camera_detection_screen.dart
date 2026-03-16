import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/object_detection_service.dart';
import 'add_edit_appliance_screen.dart';

class CameraDetectionScreen extends StatefulWidget {
  const CameraDetectionScreen({super.key});

  @override
  State<CameraDetectionScreen> createState() => _CameraDetectionScreenState();
}

class _CameraDetectionScreenState extends State<CameraDetectionScreen> {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;
  String? _errorMessage;
  ObjectDetectionService? _objectDetector;
  
  final List<DetectionResult> _detectedObjects = [];
  bool _isDetecting = false;
  Size? _imageSize;
  
  // Label mapping for display - mapping from labelmap.txt labels to app-friendly names
  static const Map<String, String> _applianceLabels = {
    // Electronics/Appliances
    'tv': 'TV',
    'laptop': 'Laptop',
    'mouse': 'Mouse',
    'remote': 'Remote',
    'keyboard': 'Keyboard',
    'cell phone': 'Mobile Phone',
    'microwave': 'Microwave',
    'refrigerator': 'Refrigerator',
    'oven': 'Oven',
    'sink': 'Sink',
    
    // Furniture
    'chair': 'Chair',
    'couch': 'Sofa',
    'bed': 'Bed',
    'dining table': 'Table',
    'toilet': 'Toilet',
    'bench': 'Bench',
    
    // Objects
    'book': 'Book',
    'clock': 'Clock',
    'vase': 'Vase',
    'bottle': 'Bottle',
    'cup': 'Cup',
    'wine glass': 'Wine Glass',
    'fork': 'Fork',
    'knife': 'Knife',
    'spoon': 'Spoon',
    'bowl': 'Bowl',
    'banana': 'Banana',
    'apple': 'Apple',
    'sandwich': 'Sandwich',
    'orange': 'Orange',
    'broccoli': 'Broccoli',
    'carrot': 'Carrot',
    'hot dog': 'Hot Dog',
    'pizza': 'Pizza',
    'donut': 'Donut',
    'cake': 'Cake',
    'person': 'Person',
    'teddy bear': 'Toy',
    'hair drier': 'Hair Dryer',
    'scissors': 'Scissors',
    'toothbrush': 'Toothbrush',
    
    // Vehicles
    'bicycle': 'Bicycle',
    'car': 'Car',
    'motorcycle': 'Motorcycle',
    'airplane': 'Airplane',
    'bus': 'Bus',
    'train': 'Train',
    'truck': 'Truck',
    'boat': 'Boat',
    
    // Animals
    'bird': 'Bird',
    'cat': 'Cat',
    'dog': 'Dog',
    'horse': 'Horse',
    'sheep': 'Sheep',
    'cow': 'Cow',
    'elephant': 'Elephant',
    'bear': 'Bear',
    'zebra': 'Zebra',
    'giraffe': 'Giraffe',
    
    // Sports/Outdoor
    'frisbee': 'Frisbee',
    'skis': 'Skis',
    'snowboard': 'Snowboard',
    'sports ball': 'Sports Ball',
    'kite': 'Kite',
    'baseball bat': 'Baseball Bat',
    'baseball glove': 'Baseball Glove',
    'skateboard': 'Skateboard',
    'surfboard': 'Surfboard',
    'tennis racket': 'Tennis Racket',
    
    // Personal items
    'backpack': 'Backpack',
    'umbrella': 'Umbrella',
    'handbag': 'Handbag',
    'tie': 'Tie',
    'suitcase': 'Suitcase',
    
    // Other
    'potted plant': 'Potted Plant',
    'toaster': 'Toaster',
  };

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeObjectDetector() async {
    try {
      _objectDetector = ObjectDetectionService();
      await _objectDetector!.initialize();
      debugPrint('Custom TFLite model initialized successfully');
    } catch (e) {
      debugPrint('Error initializing TFLite model: $e');
    }
  }

  Future<void> _initializeCamera() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      setState(() {
        _errorMessage = 'Camera permission is required';
      });
      return;
    }

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _errorMessage = 'No cameras available';
        });
        return;
      }

      final camera = _cameras.first;
      _cameraController = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );

      await _cameraController!.initialize();
      await _initializeObjectDetector();
      
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
        _cameraController!.startImageStream(_processCameraImage);
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      setState(() {
        _errorMessage = 'Error initializing camera: $e';
      });
    }
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isDetecting || _objectDetector == null || !_objectDetector!.isInitialized) return;
    _isDetecting = true;

    try {
      // Process with custom TFLite model
      final results = await _objectDetector!.processCameraImage(image);
      
      if (mounted) {
        setState(() {
          _detectedObjects.clear();
          _detectedObjects.addAll(results);
          _imageSize = Size(image.width.toDouble(), image.height.toDouble());
        });
        
        if (results.isNotEmpty) {
          debugPrint('=== Detected ${results.length} object(s) ===');
          for (var result in results) {
            debugPrint('Object: [${result.label} (${(result.confidence * 100).toStringAsFixed(0)}%)');
          }
        }
      }
    } catch (e) {
      debugPrint('Detection error: $e');
    } finally {
      _isDetecting = false;
    }
  }

  String _getApplianceLabel(String label) {
    final lowerLabel = label.toLowerCase().trim();
    return _applianceLabels[lowerLabel] ?? label; // Return original if not found
  }

  @override
  void dispose() {
    _cameraController?.stopImageStream();
    _cameraController?.dispose();
    _objectDetector?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detect Object'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isInitialized) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Initializing camera and model...'),
          ],
        ),
      );
    }

    return Stack(
      children: [
        // Camera preview
        SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: CameraPreview(_cameraController!),
        ),
        
        // Detection overlay
        ..._buildDetectionOverlays(),
        
        // Instructions
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _detectedObjects.isEmpty 
                  ? 'Point camera at objects to detect them'
                  : 'Detected ${_detectedObjects.length} object(s)',
              style: const TextStyle(color: Colors.white, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  // Confidence threshold - 50% for reliable detections
  static const double _confidenceThreshold = 0.5;

  List<Widget> _buildDetectionOverlays() {
    if (_detectedObjects.isEmpty || _cameraController == null || _imageSize == null) {
      return [];
    }

    final overlays = <Widget>[];
    final size = MediaQuery.of(context).size;
    final previewSize = _cameraController!.value.previewSize!;

    // Scale factors - need to account for camera rotation
    final double scaleX = size.width / previewSize.height;
    final double scaleY = size.height / previewSize.width;

    for (int i = 0; i < _detectedObjects.length; i++) {
      final detection = _detectedObjects[i];
      
      // Filter by confidence threshold
      if (detection.confidence < _confidenceThreshold) {
        continue;
      }

      // Map label to friendly name
      final label = _getApplianceLabel(detection.label);
      
      // Calculate bounding box positions
      final left = detection.left * scaleX;
      final top = detection.top * scaleY;
      final width = ((detection.right - detection.left) * scaleX).clamp(40.0, size.width);
      final height = ((detection.bottom - detection.top) * scaleY).clamp(40.0, size.height);

      overlays.add(
        Positioned(
          left: left,
          top: top,
          child: GestureDetector(
            onTap: () => _addAppliance(label),
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF1565C0), width: 3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -1,
                    left: -1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1565C0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${(detection.confidence * 100).toStringAsFixed(0)}%',
                            style: const TextStyle(color: Colors.white70, fontSize: 9),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return overlays;
  }

  void _addAppliance(String type) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditApplianceScreen(initialType: type),
      ),
    );
  }
}
