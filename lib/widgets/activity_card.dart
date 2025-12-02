import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/activity_model.dart';

class ActivityCard extends StatelessWidget {
  final ActivityModel activity;
  final VoidCallback? onDelete;

  const ActivityCard({super.key, required this.activity, this.onDelete});

  @override
  Widget build(BuildContext context) {
    Widget leading;
    try {
      if (activity.imagePath != null) {
        final file = File(activity.imagePath!);
        if (file.existsSync()) {
          leading = Image.file(file, width: 60, fit: BoxFit.cover);
        } else if (activity.imageBase64 != null && activity.imageBase64!.isNotEmpty) {
          leading = Image.memory(base64Decode(activity.imageBase64!), width: 60, fit: BoxFit.cover);
        } else {
          leading = Container(width: 60, color: Colors.grey[300], child: const Icon(Icons.image_not_supported));
        }
      } else if (activity.imageBase64 != null && activity.imageBase64!.isNotEmpty) {
        leading = Image.memory(base64Decode(activity.imageBase64!), width: 60, fit: BoxFit.cover);
      } else {
        leading = Container(width: 60, color: Colors.grey[300], child: const Icon(Icons.image_not_supported));
      }
    } catch (e) {
      leading = Container(width: 60, color: Colors.grey[300], child: const Icon(Icons.error));
    }

    return Card(
      child: ListTile(
        leading: leading,
        title: Text("Lat: ${activity.latitude}, Lng: ${activity.longitude}"),
        subtitle: Text(activity.timestamp),
        trailing: IconButton(
          icon: const Icon(Icons.delete),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
