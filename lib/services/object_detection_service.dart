import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// Detection result from the TFLite model
class DetectionResult {
  final String label;
  final double confidence;
  final double left;
  final double top;
  final double right;
  final double bottom;

  DetectionResult({
    required this.label,
    required this.confidence,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });
}

/// Service for object detection using custom TFLite model
class ObjectDetectionService {
  Interpreter? _interpreter;
  List<String>? _labels;
  bool _isInitialized = false;
  Map<int, Object>? _outputBuffer;
  
  // Model input size (depends on your model, commonly 300x300 or 320x320 for SSD)
  static const int inputSize = 300;
  
  // Number of output detections
  static const int numDetections = 10;

  bool get isInitialized => _isInitialized;

  /// Initialize the TFLite model and labels
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Load the TFLite model
      final modelPath = 'assets/models/detect.tflite';
      _interpreter = await Interpreter.fromAsset(
        modelPath,
        options: InterpreterOptions()..threads = 4,
      );
      
      // Load labels from labelmap.txt
      _labels = await _loadLabels('assets/models/labelmap.txt');
      
      _isInitialized = true;
      print('ObjectDetectionService initialized with ${_labels?.length ?? 0} labels');
    } catch (e) {
      print('Error initializing ObjectDetectionService: $e');
      rethrow;
    }
  }

  /// Load labels from the labelmap file
  Future<List<String>> _loadLabels(String assetPath) async {
    try {
      final labelData = await rootBundle.loadString(assetPath);
      final labels = labelData
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty && line != '???')
          .toList();
      return labels;
    } catch (e) {
      print('Error loading labels: $e');
      return [];
    }
  }

  /// Process camera image and return detection results
  Future<List<DetectionResult>> detectFromCameraImage(
    Uint8List imageBytes,
    int imageWidth,
    int imageHeight,
  ) async {
    if (!_isInitialized || _interpreter == null) {
      throw Exception('ObjectDetectionService not initialized');
    }

    try {
      // Pre-process the image
      final input = _preProcessImage(imageBytes, imageWidth, imageHeight);
      if (input == null) {
        return [];
      }

      // Run inference
      final output = _runInference(input);
      
      // Parse results
      final results = _parseResults(output, imageWidth, imageHeight);
      
      return results;
    } catch (e) {
      print('Error detecting objects: $e');
      return [];
    }
  }

  /// Pre-process image for TFLite input
  /// Use Float32List - TFLite handles the reshape internally based on model's input tensor
  Float32List? _preProcessImage(Uint8List imageBytes, int width, int height) {
    try {
      double scaleX = width / inputSize;
      double scaleY = height / inputSize;
      
      // Use Float32List - TFLite expects normalized float values
      final input = Float32List(inputSize * inputSize * 3);
      
      int inputIndex = 0;
      for (int y = 0; y < inputSize; y++) {
        for (int x = 0; x < inputSize; x++) {
          int srcX = (x * scaleX).clamp(0, width - 1).toInt();
          int srcY = (y * scaleY).clamp(0, height - 1).toInt();
          int srcIndex = (srcY * width + srcX) * 3;
          
          if (srcIndex + 2 < imageBytes.length) {
            // Normalize to [0, 1]
            input[inputIndex++] = imageBytes[srcIndex] / 255.0;     // R
            input[inputIndex++] = imageBytes[srcIndex + 1] / 255.0; // G
            input[inputIndex++] = imageBytes[srcIndex + 2] / 255.0; // B
          } else {
            input[inputIndex++] = 0.5;
            input[inputIndex++] = 0.5;
            input[inputIndex++] = 0.5;
          }
        }
      }
      
      return input;
    } catch (e) {
      print('Error pre-processing image: $e');
      return null;
    }
  }

  /// Run inference on the pre-processed image
  Map<int, Object>? _runInference(Float32List input) {
    try {
      // Get input tensor shape from the model
      final inputTensor = _interpreter!.getInputTensor(0);
      final inputShape = inputTensor.shape;
      print('Input tensor shape: ${inputShape}');
      
      // Reshape input to match model's expected input [1, 300, 300, 3]
      final reshapedInput = input.reshape([1, inputSize, inputSize, 3]);
      
      // Get output tensor info
      final outputTensor = _interpreter!.getOutputTensor(0);
      final outputShape = outputTensor.shape;
      print('Output tensor shape: ${outputShape}');
      
      // Create output buffer based on model's output shape
      final outputLocations = List<double>.filled(outputShape[1], 0);
      
      final output = {
        0: outputLocations,
      };
      
      // Run inference
      _interpreter!.run(reshapedInput, output);
      
      return output;
    } catch (e) {
      print('Error running inference: $e');
      return null;
    }
  }

  /// Parse inference results into DetectionResult objects
  List<DetectionResult> _parseResults(
    Map<int, Object>? output, 
    int imageWidth, 
    int imageHeight,
  ) {
    if (output == null || _labels == null) return [];

    final results = <DetectionResult>[];
    
    try {
      final locations = output[0] as List<double>;
      final classes = output[1] as List<double>;
      final scores = output[2] as List<double>;
      final numDetectionsValue = output[3] as List<double>;
      
      final numDetections = numDetectionsValue[0].toInt();
      
      const confidenceThreshold = 0.5;

      for (int i = 0; i < numDetections && i < numDetections; i++) {
        final score = scores[i];
        if (score < confidenceThreshold) continue;

        final classIndex = classes[i].toInt();
        final label = _labels!.length > classIndex ? _labels![classIndex] : 'Unknown';
        
        // Get bounding box coordinates (normalized 0-1)
        final boxStart = i * 4;
        final yMin = locations[boxStart];
        final xMin = locations[boxStart + 1];
        final yMax = locations[boxStart + 2];
        final xMax = locations[boxStart + 3];
        
        // Convert to image coordinates
        final left = xMin * imageWidth;
        final top = yMin * imageHeight;
        final right = xMax * imageWidth;
        final bottom = yMax * imageHeight;

        results.add(DetectionResult(
          label: label,
          confidence: score,
          left: left,
          top: top,
          right: right,
          bottom: bottom,
        ));
      }
    } catch (e) {
      print('Error parsing results: $e');
    }

    return results;
  }

  /// Process a camera image from CameraImage format (camera package)
  Future<List<DetectionResult>> processCameraImage(
    dynamic cameraImage,
  ) async {
    try {
      // Get image dimensions
      final width = cameraImage.width;
      final height = cameraImage.height;
      
      // Convert to Uint8List (BGRA8888 on iOS, NV21 on Android)
      final Uint8List imageBytes = _convertCameraImage(cameraImage);
      
      // If the format is not RGB, we need to convert it
      // For now, try direct detection
      return detectFromCameraImage(imageBytes, width, height);
    } catch (e) {
      print('Error processing camera image: $e');
      return [];
    }
  }

  /// Convert camera image format to Uint8List
  Uint8List _convertCameraImage(dynamic cameraImage) {
    // Handle different camera image formats (NV21, BGRA8888, YUV420, etc.)
    if (cameraImage.planes.isNotEmpty) {
      final plane = cameraImage.planes.first;
      return plane.bytes;
    }
    throw Exception('No image planes available');
  }

  /// Close the interpreter and release resources
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _labels = null;
    _isInitialized = false;
  }
}

/// Extension to reshape Float32List to 4D tensor
extension Float32ListReshape on Float32List {
  /// Reshape to [batch, height, width, channels] format for TFLite
  List<dynamic> reshape(List<int> shape) {
    if (shape.length != 4) {
      throw Exception('TFLite expects 4D tensor [batch, height, width, channels], got ${shape.length}D');
    }
    
    final batch = shape[0];
    final height = shape[1];
    final width = shape[2];
    final channels = shape[3];
    
    final expectedLength = batch * height * width * channels;
    if (length != expectedLength) {
      throw Exception('Cannot reshape: total size mismatch. Expected $expectedLength, got $length');
    }
    
    // Return as nested lists - TFLite accepts this format
    final result = List<dynamic>.generate(batch, (b) {
      return List<dynamic>.generate(height, (y) {
        return List<dynamic>.generate(width, (x) {
          return List<dynamic>.generate(channels, (c) {
            final index = b * height * width * channels + y * width * channels + x * channels + c;
            return this[index];
          });
        });
      });
    });
    
    return result;
  }
}

/// Extension to reshape Uint8List to 4D tensor
extension Uint8ListReshape on Uint8List {
  /// Reshape to [batch, height, width, channels] format for TFLite
  List<dynamic> reshape(List<int> shape) {
    if (shape.length != 4) {
      throw Exception('TFLite expects 4D tensor [batch, height, width, channels], got ${shape.length}D');
    }
    
    final batch = shape[0];
    final height = shape[1];
    final width = shape[2];
    final channels = shape[3];
    
    final expectedLength = batch * height * width * channels;
    if (length != expectedLength) {
      throw Exception('Cannot reshape: total size mismatch. Expected $expectedLength, got $length');
    }
    
    // Return as nested lists - TFLite accepts this format
    final result = List<dynamic>.generate(batch, (b) {
      return List<dynamic>.generate(height, (y) {
        return List<dynamic>.generate(width, (x) {
          return List<dynamic>.generate(channels, (c) {
            final index = b * height * width * channels + y * width * channels + x * channels + c;
            return this[index];
          });
        });
      });
    });
    
    return result;
  }
}
