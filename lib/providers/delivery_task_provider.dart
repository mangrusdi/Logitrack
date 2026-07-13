import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../api_service.dart';
import '../delivery_task_model.dart';

/// Enum untuk status loading data
enum TaskState { initial, loading, loaded, error }

class DeliveryTaskProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  TaskState _state = TaskState.initial;
  List<DeliveryTask>? _apiTasks;
  String? _errorMessage;
  bool _isSavingToFirestore = false;

  // Getters
  TaskState get state => _state;
  List<DeliveryTask>? get apiTasks => _apiTasks;
  String? get errorMessage => _errorMessage;
  bool get isSavingToFirestore => _isSavingToFirestore;
  bool get showingApiData => _apiTasks != null;

  /// Memuat data tugas dari API
  Future<void> fetchApiTasks() async {
    _state = TaskState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final tasks = await _apiService.fetchDeliveryTasks();
      _apiTasks = tasks;
      _state = TaskState.loaded;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _state = TaskState.error;
      notifyListeners();
    }
  }

  /// Menyimpan data dari API ke Firestore
  Future<int> saveApiTasksToFirestore() async {
    if (_apiTasks == null || _apiTasks!.isEmpty) return 0;

    _isSavingToFirestore = true;
    notifyListeners();

    int successCount = 0;
    try {
      final batch = FirebaseFirestore.instance.batch();
      final collection = FirebaseFirestore.instance.collection(
        'delivery_tasks',
      );

      for (final task in _apiTasks!) {
        final docRef = collection.doc();
        batch.set(docRef, {
          'id': task.id,
          'title': task.title,
          'isCompleted': task.isCompleted,
          'photoUrl': null,
        });
        successCount++;
      }

      await batch.commit();
      _isSavingToFirestore = false;
      notifyListeners();
      return successCount;
    } catch (e) {
      _isSavingToFirestore = false;
      notifyListeners();
      rethrow;
    }
  }
}
