import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';
import 'delivery_task_model.dart';
import 'delivery_detail_page.dart';
import 'qr_scanner_page.dart';
import 'providers/delivery_task_provider.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<DeliveryTask>? _currentFirestoreTasks;
  bool _firestoreHasData = false;

  @override
  void initState() {
    super.initState();
    // Ambil data dari API melalui provider saat pertama kali halaman dimuat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<DeliveryTaskProvider>(
        context,
        listen: false,
      );
      if (provider.state == TaskState.initial) {
        provider.fetchApiTasks();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('LogiTrack - Dashboard'),
        actions: [
          Consumer<DeliveryTaskProvider>(
            builder: (context, provider, _) {
              if (provider.showingApiData &&
                  !provider.isSavingToFirestore &&
                  !_firestoreHasData) {
                return IconButton(
                  icon: const Icon(Icons.save_alt),
                  onPressed: () => _saveApiTasksToFirestore(provider),
                  tooltip: 'Simpan data dummy ke database',
                );
              }
              return const SizedBox.shrink();
            },
          ),
          Consumer<DeliveryTaskProvider>(
            builder: (context, provider, _) {
              return IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => provider.fetchApiTasks(),
                tooltip: 'Muat ulang data dummy',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () {
              final provider = Provider.of<DeliveryTaskProvider>(
                context,
                listen: false,
              );
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => QrScannerPage(
                    firestoreTasks: _currentFirestoreTasks,
                    apiTasks: provider.apiTasks,
                  ),
                ),
              );
            },
            tooltip: 'Scan QR Code',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().signOut();
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_circle, size: 40, color: Colors.green),
                const SizedBox(height: 16),
                Text(
                  'Selamat Datang, ${user?.email ?? 'Tidak diketahui'}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'UID: ${user?.uid ?? 'Tidak diketahui'}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Daftar Pengiriman:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Expanded(child: _buildTaskListSection()),
        ],
      ),
    );
  }

  Future<void> _saveApiTasksToFirestore(DeliveryTaskProvider provider) async {
    try {
      final successCount = await provider.saveApiTasksToFirestore();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$successCount tugas berhasil disimpan ke Firestore!',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan ke database: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  /// Membangun bagian daftar tugas dengan data dari Firestore atau API
  Widget _buildTaskListSection() {
    return StreamBuilder<List<DeliveryTask>>(
      stream: _getFirestoreTasksStream(),
      builder: (context, snapshot) {
        // Jika ada error pada Firestore, tampilkan data API
        if (snapshot.hasError) {
          return _buildApiDataSection();
        }

        // Saat menunggu Firestore, tampilkan data API jika sudah ada
        if (snapshot.connectionState == ConnectionState.waiting) {
          final provider = Provider.of<DeliveryTaskProvider>(
            context,
            listen: false,
          );
          if (provider.showingApiData) {
            return _buildApiDataSection();
          }
          return const Center(child: CircularProgressIndicator());
        }

        final firestoreTasks = snapshot.data ?? [];

        // Keep reference for QR scanner
        if (firestoreTasks.isNotEmpty) {
          _currentFirestoreTasks = firestoreTasks;
        }

        // Update _firestoreHasData untuk menyembunyikan tombol simpan
        if (firestoreTasks.isNotEmpty && !_firestoreHasData) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _firestoreHasData = true;
              });
            }
          });
        }

        // Jika Firestore kosong, tampilkan data API
        if (firestoreTasks.isEmpty) {
          return _buildApiDataSection();
        }

        return _buildTaskList(firestoreTasks, 'Data dari Firestore');
      },
    );
  }

  /// Stream data dari Firestore
  Stream<List<DeliveryTask>> _getFirestoreTasksStream() {
    return FirebaseFirestore.instance
        .collection('delivery_tasks')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => DeliveryTask.fromFirestore(doc))
              .toList(),
        );
  }

  /// Membangun tampilan data API (dengan Consumer untuk mendengarkan state provider)
  Widget _buildApiDataSection() {
    return Consumer<DeliveryTaskProvider>(
      builder: (context, provider, _) {
        // Loading state
        if (provider.state == TaskState.loading) {
          return const Center(child: CircularProgressIndicator());
        }

        // Error state
        if (provider.state == TaskState.error) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                const Text('Gagal memuat data pengiriman'),
                const SizedBox(height: 8),
                Text(
                  provider.errorMessage ?? '',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                  onPressed: () => provider.fetchApiTasks(),
                ),
              ],
            ),
          );
        }

        // Initial state (belum ada data)
        if (provider.apiTasks == null) {
          return const Center(child: Text('Belum ada tugas pengiriman'));
        }

        // Loaded state - tampilkan data API
        final tasks = provider.apiTasks!;
        return Column(
          children: [
            if (!provider.isSavingToFirestore)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.cloud_download),
                    label: Text('Simpan ${tasks.length} Data ke Database'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blueAccent,
                      side: const BorderSide(color: Colors.blueAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => _saveApiTasksToFirestore(provider),
                  ),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 8),
                      Text(
                        'Menyimpan ke database...',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: const Text(
                'Data dummy dari API',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.right,
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: tasks.length,
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  return _AnimatedTaskTile(
                    index: index,
                    task: task,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DeliveryDetailPage(task: task),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  /// Membangun tampilan daftar tugas dari Firestore
  Widget _buildTaskList(List<DeliveryTask> tasks, String source) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(
            source,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.right,
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              return _AnimatedTaskTile(
                index: index,
                task: task,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DeliveryDetailPage(task: task),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Widget tile tugas dengan animasi masuk (stagger fade + slide up)
class _AnimatedTaskTile extends StatefulWidget {
  final int index;
  final DeliveryTask task;
  final VoidCallback onTap;

  const _AnimatedTaskTile({
    required this.index,
    required this.task,
    required this.onTap,
  });

  @override
  State<_AnimatedTaskTile> createState() => _AnimatedTaskTileState();
}

class _AnimatedTaskTileState extends State<_AnimatedTaskTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    // Stagger: setiap item delay 50ms
    Future.delayed(Duration(milliseconds: widget.index * 50), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: ListTile(
          leading: Icon(
            Icons.local_shipping,
            color: widget.task.isCompleted ? Colors.green : Colors.orange,
          ),
          title: Text(widget.task.title),
          subtitle: Text(
            widget.task.isCompleted ? 'Selesai' : 'Dalam Proses',
            style: TextStyle(
              color: widget.task.isCompleted ? Colors.green : Colors.orange,
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: widget.onTap,
        ),
      ),
    );
  }
}
