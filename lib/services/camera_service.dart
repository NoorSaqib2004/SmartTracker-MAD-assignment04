import 'package:camera/camera.dart';

class CameraService {
  static Future<CameraController> initializeCamera() async {
    final cameras = await availableCameras();
    final controller =
        CameraController(cameras.first, ResolutionPreset.medium);
    await controller.initialize();
    return controller;
  }
}
