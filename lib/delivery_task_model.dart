import 'package:cloud_firestore/cloud_firestore.dart';

class DeliveryTask {
  final String? docId;
  final int id;
  final String title;
  bool isCompleted;
  String? photoUrl;

  DeliveryTask({
    this.docId,
    required this.id,
    required this.title,
    required this.isCompleted,
    this.photoUrl,
  });

  factory DeliveryTask.fromJson(Map<String, dynamic> json) {
    return DeliveryTask(
      id: json['id'],
      title: json['title'],
      isCompleted: json['completed'],
      photoUrl: json['photoUrl'],
    );
  }

  factory DeliveryTask.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DeliveryTask(
      docId: doc.id,
      id: data['id'] ?? 0,
      title: data['title'] ?? '',
      isCompleted: data['isCompleted'] ?? false,
      photoUrl: data['photoUrl'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted,
      'photoUrl': photoUrl,
    };
  }
}
