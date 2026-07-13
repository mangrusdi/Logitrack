import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'delivery_task_model.dart';
import 'delivery_detail_page.dart';

class QrScannerPage extends StatefulWidget {
  final List<DeliveryTask>? firestoreTasks;
  final List<DeliveryTask>? apiTasks;

  const QrScannerPage({super.key, this.firestoreTasks, this.apiTasks});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;
  bool _isTorchOn = false;
  String? _lastScannedValue;
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || _isLoading) return;

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? value = barcodes.first.rawValue;
    if (value == null || value.isEmpty || value == _lastScannedValue) return;

    setState(() {
      _isProcessing = true;
      _lastScannedValue = value;
    });

    // Vibrate or beep feedback
    HapticFeedback.mediumImpact();

    // Try to extract task ID from scanned data
    String? taskId;
    String? taskTitle;

    // Attempt to parse as JSON
    try {
      final Map<String, dynamic> json = jsonDecode(value);
      taskId =
          json['taskId']?.toString() ??
          json['id']?.toString() ??
          json['deliveryId']?.toString();
      taskTitle = json['title']?.toString();
    } catch (_) {
      // Not JSON, use raw value as task ID
      taskId = value;
    }

    if (!mounted) return;

    // First, try to find the task in local lists
    DeliveryTask? foundTask;

    // Search in firestore tasks
    if (widget.firestoreTasks != null) {
      try {
        foundTask = widget.firestoreTasks!.firstWhere(
          (t) =>
              t.docId == taskId ||
              t.id.toString() == taskId ||
              t.title.toLowerCase().contains(taskId!.toLowerCase()),
        );
      } catch (_) {
        foundTask = null;
      }
    }

    // Search in API tasks
    if (foundTask == null && widget.apiTasks != null) {
      try {
        foundTask = widget.apiTasks!.firstWhere(
          (t) => t.id.toString() == taskId,
        );
      } catch (_) {
        foundTask = null;
      }
    }

    // If not found locally, search in Firestore
    if (foundTask == null && taskId != null) {
      setState(() => _isLoading = true);

      try {
        // Try finding by document ID first
        DocumentSnapshot doc;
        try {
          doc = await FirebaseFirestore.instance
              .collection('delivery_tasks')
              .doc(taskId)
              .get();
          if (doc.exists) {
            foundTask = DeliveryTask.fromFirestore(doc);
          }
        } catch (_) {
          // docId might not be valid
        }

        // If not found by docId, try by the 'id' field
        if (foundTask == null) {
          final querySnapshot = await FirebaseFirestore.instance
              .collection('delivery_tasks')
              .where('id', isEqualTo: int.tryParse(taskId))
              .limit(1)
              .get();

          if (querySnapshot.docs.isNotEmpty) {
            foundTask = DeliveryTask.fromFirestore(querySnapshot.docs.first);
          }
        }

        // Try searching by title
        if (foundTask == null) {
          final querySnapshot = await FirebaseFirestore.instance
              .collection('delivery_tasks')
              .where('title', isEqualTo: taskTitle ?? taskId)
              .limit(1)
              .get();

          if (querySnapshot.docs.isNotEmpty) {
            foundTask = DeliveryTask.fromFirestore(querySnapshot.docs.first);
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal mencari tugas: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }

      setState(() => _isLoading = false);
    }

    if (!mounted) return;

    if (foundTask != null) {
      // Task found, navigate to detail page
      _showTaskFoundDialog(foundTask);
    } else {
      // Task not found, show options
      _showScannedValueDialog(taskId ?? value);
    }
  }

  void _showTaskFoundDialog(DeliveryTask task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 8),
            Text('Tugas Ditemukan!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  task.isCompleted ? Icons.check_circle : Icons.pending,
                  size: 16,
                  color: task.isCompleted ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 4),
                Text(
                  task.isCompleted ? 'Selesai' : 'Dalam Proses',
                  style: TextStyle(
                    color: task.isCompleted ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // tutup dialog
              setState(() {
                _isProcessing = false;
                _lastScannedValue = null;
              });
            },
            child: const Text('Scan Lagi'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // tutup dialog
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DeliveryDetailPage(task: task),
                ),
              );
            },
            child: const Text('Lihat Detail'),
          ),
        ],
      ),
    );
  }

  void _showScannedValueDialog(String value) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.qr_code, size: 28),
            SizedBox(width: 8),
            Text('QR Code Terdeteksi'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Data QR Code:'),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                value,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tidak ditemukan tugas pengiriman yang sesuai dengan data ini.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isProcessing = false;
                _lastScannedValue = null;
              });
            },
            child: const Text('Scan Lagi'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isProcessing = false;
                _lastScannedValue = null;
              });
            },
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Pengiriman'),
        actions: [
          IconButton(
            icon: Icon(
              _isTorchOn ? Icons.flash_on : Icons.flash_off,
              color: _isTorchOn ? Colors.yellow : Colors.white,
            ),
            onPressed: () {
              _controller.toggleTorch();
              setState(() => _isTorchOn = !_isTorchOn);
            },
            tooltip: 'Nyalakan Flash',
          ),
          IconButton(
            icon: const Icon(Icons.switch_camera),
            onPressed: () => _controller.switchCamera(),
            tooltip: 'Ganti Kamera',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Kamera scanner
          MobileScanner(controller: _controller, onDetect: _onDetect),

          // Overlay panduan scan
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.qr_code_scanner,
                    size: 60,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Arahkan kamera ke\nQR Code pengiriman',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Indikator pemrosesan
          if (_isProcessing || _isLoading)
            Container(
              color: Colors.black26,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Memproses QR Code...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
