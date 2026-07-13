import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'delivery_task_model.dart';
import 'location_service.dart';

class DeliveryDetailPage extends StatefulWidget {
  final DeliveryTask task;
  const DeliveryDetailPage({super.key, required this.task});

  @override
  State<DeliveryDetailPage> createState() => _DeliveryDetailPageState();
}

class _DeliveryDetailPageState extends State<DeliveryDetailPage> {
  XFile? _imageFile;
  bool _isUploading = false;
  double _uploadProgress = 0;
  String? _uploadedUrl;
  bool _isLoadingPhoto = true;
  StreamSubscription<TaskSnapshot>? _uploadSubscription;

  // State untuk GPS
  final LocationService _locationService = LocationService();
  Position? _currentPosition;
  bool _isLoadingLocation = false;

  @override
  void initState() {
    super.initState();
    _loadExistingPhoto();
  }

  @override
  void dispose() {
    _uploadSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadExistingPhoto() async {
    if (widget.task.docId == null) {
      if (mounted) {
        setState(() => _isLoadingPhoto = false);
      }
      return;
    }

    try {
      final docSnapshot = await FirebaseFirestore.instance
          .collection('delivery_tasks')
          .doc(widget.task.docId!)
          .get();

      if (docSnapshot.exists && mounted) {
        final data = docSnapshot.data();
        final photoUrl = data?['photoUrl'] as String?;
        if (photoUrl != null && photoUrl.isNotEmpty) {
          setState(() {
            _uploadedUrl = photoUrl;
            _isLoadingPhoto = false;
          });
        } else {
          setState(() => _isLoadingPhoto = false);
        }
      } else if (mounted) {
        setState(() => _isLoadingPhoto = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingPhoto = false);
      }
    }
  }

  Future<void> _pickImageFromCamera() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.camera,
      );
      if (pickedFile != null && mounted) {
        setState(() {
          _imageFile = pickedFile;
          _uploadedUrl = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengakses kamera.')),
        );
      }
    }
  }

  /// Menampilkan bottom sheet pilih sumber gambar
  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pilih Sumber Gambar',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.blue),
                title: const Text('Ambil dari Kamera'),
                subtitle: const Text('Gunakan kamera untuk memotret bukti'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromCamera();
                },
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.green),
                title: const Text('Pilih dari Galeri'),
                subtitle: const Text('Ambil foto dari galeri perangkat'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromGallery();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Memilih gambar dari galeri
  Future<void> _pickImageFromGallery() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
      );
      if (pickedFile != null && mounted) {
        setState(() {
          _imageFile = pickedFile;
          _uploadedUrl = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengakses galeri.')),
        );
      }
    }
  }

  /// Mendapatkan koordinat GPS saat ini
  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      final position = await _locationService.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentPosition = position;
          _isLoadingLocation = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lokasi berhasil direkam: ${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mendapatkan lokasi: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _uploadPhoto() async {
    if (_imageFile == null) return;

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
    });

    try {
      // Cek autentikasi
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw FirebaseException(
          plugin: 'firebase_auth',
          code: 'unauthenticated',
          message: 'Sesi login telah berakhir. Silakan login ulang.',
        );
      }

      final fileName =
          'proof_${widget.task.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child(
        'delivery_proofs/${user.uid}/$fileName',
      );

      // Upload dengan metadata content type
      final metadata = SettableMetadata(contentType: 'image/jpeg');
      final UploadTask uploadTask;
      if (kIsWeb) {
        final Uint8List bytes = await _imageFile!.readAsBytes();
        uploadTask = ref.putData(bytes, metadata);
      } else {
        final file = File(_imageFile!.path);
        uploadTask = ref.putFile(file, metadata);
      }

      // Dengarkan progress upload
      _uploadSubscription = uploadTask.snapshotEvents.listen(
        (TaskSnapshot snapshot) {
          if (!mounted) return;
          setState(() {
            _uploadProgress = snapshot.bytesTransferred / snapshot.totalBytes;
          });
        },
        cancelOnError: true,
        onDone: () {
          _uploadSubscription = null;
        },
      );

      await uploadTask;
      _uploadSubscription?.cancel();
      _uploadSubscription = null;

      final downloadUrl = await ref.getDownloadURL();
      if (!mounted) return;

      // Simpan URL ke Firestore jika task memiliki docId
      String snackBarMessage;
      if (widget.task.docId != null) {
        widget.task.photoUrl = downloadUrl;
        await FirebaseFirestore.instance
            .collection('delivery_tasks')
            .doc(widget.task.docId)
            .update({'photoUrl': downloadUrl});
        snackBarMessage = 'Foto berhasil diunggah dan tersimpan!';
      } else {
        snackBarMessage =
            'Foto berhasil diunggah ke penyimpanan. (Data dummy tidak dapat disimpan ke database)';
      }

      if (mounted) {
        setState(() {
          _uploadedUrl = downloadUrl;
          _isUploading = false;
          _imageFile = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(snackBarMessage),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } on FirebaseException catch (e) {
      _uploadSubscription?.cancel();
      _uploadSubscription = null;
      if (mounted) {
        setState(() => _isUploading = false);

        String message;
        switch (e.code) {
          case 'unauthorized':
            message =
                'Tidak memiliki izin untuk mengunggah.\nPastikan Firebase Storage sudah diaktifkan dan aturan keamanannya mengizinkan upload.';
            break;
          case 'unauthenticated':
            message = 'Sesi login telah berakhir. Silakan login ulang.';
            break;
          case 'object-not-found':
            message = 'Bucket penyimpanan tidak ditemukan.';
            break;
          case 'project-not-found':
            message = 'Proyek Firebase tidak ditemukan.';
            break;
          case 'quota-exceeded':
            message = 'Kuota penyimpanan Firebase telah habis.';
            break;
          case 'network-error':
            message = 'Tidak ada koneksi internet. Periksa koneksi Anda.';
            break;
          case 'canceled':
            message = 'Upload dibatalkan.';
            break;
          default:
            message = 'Gagal mengunggah foto: ${e.message}';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      _uploadSubscription?.cancel();
      _uploadSubscription = null;
      if (mounted) {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunggah foto: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Detail: ${widget.task.id}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.task.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Status: ${widget.task.isCompleted ? "Selesai" : "Dalam Proses"}',
            ),
            const SizedBox(height: 24),
            const Text(
              'Bukti Pengiriman:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            // Area gambar
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: _isLoadingPhoto
                  ? const Center(child: CircularProgressIndicator())
                  : _uploadedUrl != null
                  ? Image.network(
                      _uploadedUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.broken_image,
                                size: 48,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Gagal memuat gambar',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        );
                      },
                    )
                  : _imageFile == null
                  ? const Center(child: Text('Belum ada gambar'))
                  : kIsWeb
                  ? Image.network(_imageFile!.path, fit: BoxFit.cover)
                  : Image.file(File(_imageFile!.path), fit: BoxFit.cover),
            ),
            // Progress upload
            if (_isUploading) ...[
              const SizedBox(height: 16),
              Column(
                children: [
                  LinearProgressIndicator(
                    value: _uploadProgress,
                    minHeight: 8,
                    backgroundColor: Colors.grey[300],
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${(_uploadProgress * 100).toStringAsFixed(0)}% - Mengunggah...',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ],
            // Status tersimpan
            if (_uploadedUrl != null && !_isUploading) ...[
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Foto tersimpan di Firebase Storage',
                    style: TextStyle(color: Colors.green, fontSize: 12),
                  ),
                ],
              ),
            ],
            // Info data dummy
            if (widget.task.docId == null &&
                _uploadedUrl == null &&
                !_isUploading)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  '* Data dummy dari API. Foto tidak dapat disimpan ke database.',
                  style: TextStyle(fontSize: 11, color: Colors.orange),
                ),
              ),
            // Bagian GPS
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.red),
                const SizedBox(width: 8),
                const Text(
                  'Lokasi Pengiriman:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey.shade50,
              ),
              child: _isLoadingLocation
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Mencari sinyal GPS...',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Pastikan Anda berada di luar ruangan',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Proses ini bisa memakan waktu 15-30 detik',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    )
                  : _currentPosition != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Lokasi terekam',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Lat: ${_currentPosition!.latitude.toStringAsFixed(6)}',
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          'Lng: ${_currentPosition!.longitude.toStringAsFixed(6)}',
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          'Akurasi: ${_currentPosition!.accuracy.toStringAsFixed(0)} meter',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    )
                  : const Text(
                      'Lokasi belum direkam. Gunakan tombol GPS di bawah untuk merekam koordinat.',
                      style: TextStyle(color: Colors.grey),
                    ),
            ),
            const SizedBox(height: 24),
            // Tombol aksi
            if (_isUploading)
              const Center(child: CircularProgressIndicator())
            else if (_imageFile != null && _uploadedUrl == null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Unggah Foto'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _uploadPhoto,
                ),
              )
            else
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Ambil Foto Bukti'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _showImageSourceOptions,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: _isLoadingLocation
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _currentPosition != null
                                  ? Icons.my_location
                                  : Icons.location_searching,
                              color: _currentPosition != null
                                  ? Colors.green
                                  : null,
                            ),
                      label: Text(
                        _currentPosition != null
                            ? 'Rekam Ulang Lokasi GPS'
                            : 'Rekam Lokasi GPS',
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: _currentPosition != null
                              ? Colors.green
                              : Colors.blue,
                        ),
                        foregroundColor: Colors.black87,
                      ),
                      onPressed: _isLoadingLocation
                          ? null
                          : _getCurrentLocation,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
