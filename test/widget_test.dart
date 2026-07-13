import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/delivery_task_model.dart';

void main() {
  group('DeliveryTask Model', () {
    test('fromJson correctly parses API data with completed false', () {
      final json = {
        'id': 1,
        'title': 'Test Delivery',
        'completed': false,
      };

      final task = DeliveryTask.fromJson(json);

      expect(task.id, 1);
      expect(task.title, 'Test Delivery');
      expect(task.isCompleted, false);
      expect(task.photoUrl, isNull);
    });

    test('fromJson correctly parses API data with completed true', () {
      final json = {
        'id': 2,
        'title': 'Completed Delivery',
        'completed': true,
      };

      final task = DeliveryTask.fromJson(json);

      expect(task.id, 2);
      expect(task.title, 'Completed Delivery');
      expect(task.isCompleted, true);
    });

    test('toFirestore returns correct map', () {
      final task = DeliveryTask(
        id: 1,
        title: 'Test Delivery',
        isCompleted: false,
      );

      final map = task.toFirestore();

      expect(map['id'], 1);
      expect(map['title'], 'Test Delivery');
      expect(map['isCompleted'], false);
      expect(map['photoUrl'], isNull);
    });

    test('fromJson with photoUrl', () {
      final json = {
        'id': 3,
        'title': 'Delivery with Photo',
        'completed': true,
        'photoUrl': 'https://example.com/photo.jpg',
      };

      final task = DeliveryTask.fromJson(json);

      expect(task.id, 3);
      expect(task.title, 'Delivery with Photo');
      expect(task.isCompleted, true);
      expect(task.photoUrl, 'https://example.com/photo.jpg');
    });
  });
}
