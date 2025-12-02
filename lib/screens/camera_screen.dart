import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import '../models/activity_model.dart';
import '../providers/activity_provider.dart';
import '../services/camera_service.dart';
import '../services/location_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? controller;

  @override
  void initState() {
    super.initState();
    initCamera();
  }

  Future<void> initCamera() async {
    controller = await CameraService.initializeCamera();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (controller == null || !controller!.value.isInitialized) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: CameraPreview(controller!),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.camera),
        onPressed: () async {
          final image = await controller!.takePicture();
          final pos = await LocationService.getCurrentLocation();

          final model = ActivityModel(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            latitude: pos.latitude,
            longitude: pos.longitude,
            imagePath: image.path,
            timestamp: DateTime.now().toString(),
          );

          Provider.of<ActivityProvider>(context, listen: false)
              .addActivity(model);

          Navigator.pop(context);
        },
      ),
    );
  }
}
