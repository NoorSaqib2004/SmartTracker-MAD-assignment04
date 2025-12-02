class ActivityModel {
  final String id;
  final double latitude;
  final double longitude;
  final String? imagePath; // local file path if available
  final String? imageBase64; // server-provided base64 image
  final String timestamp;
  final String? title;

  ActivityModel({
    required this.id,
    required this.latitude,
    required this.longitude,
    this.imagePath,
    this.imageBase64,
    required this.timestamp,
    this.title,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "latitude": latitude,
        "longitude": longitude,
        "imagePath": imagePath,
        "imageBase64": imageBase64,
        "timestamp": timestamp,
        "title": title,
      };

  factory ActivityModel.fromJson(Map<String, dynamic> json) => ActivityModel(
        id: json["id"].toString(),
        latitude: (json["latitude"] as num).toDouble(),
        longitude: (json["longitude"] as num).toDouble(),
        imagePath: json["imagePath"],
        imageBase64: json["imageBase64"],
        timestamp: json["timestamp"] ?? '',
        title: json["title"],
      );
}
