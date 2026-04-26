import 'package:flutter/material.dart';
import '../../services/placement_stats_service.dart';

class PlacementStatsScreen extends StatefulWidget {
  const PlacementStatsScreen({super.key});

  @override
  State<PlacementStatsScreen> createState() => _PlacementStatsScreenState();
}

class _PlacementStatsScreenState extends State<PlacementStatsScreen> {
  int totalPlacedEntries = 0;
  int totalStudentsPlaced = 0;
  double highestPackage = 0;
  double averagePackage = 0;
  Map<String, dynamic> branchStats = {};
  Map<String, dynamic> companyStats = {};
  List<PlacementRecord> placements = [];
  bool isLoading = true;
  bool isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    final stats = await PlacementStatsService.loadFromFirestore();
    _updateStats(stats);
    setState(() => isLoading = false);
  }

  void _updateStats(Map<String, dynamic> stats) {
    totalPlacedEntries = stats['totalPlaced'] ?? 0;
    totalStudentsPlaced = stats['totalStudentsPlaced'] ?? 0;
    highestPackage = stats['highestPackage'] ?? 0.0;
    averagePackage = stats['averagePackage'] ?? 0.0;
    
    branchStats = {};
    final branchRaw = stats['branchStats'];
    if (branchRaw != null) {
      branchRaw.forEach((key, value) {
        branchStats[key.toString()] = value;
      });
    }
    
    companyStats = {};
    final companyRaw = stats['companyStats'];
    if (companyRaw != null) {
      companyRaw.forEach((key, value) {
        companyStats[key.toString()] = value;
      });
    }
    
    placements = stats['placements'] as List<PlacementRecord>? ?? [];
  }

  Future<void> _uploadExcel() async {
  setState(() => isUploading = true);
  
  try {
    final stats = await PlacementStatsService.uploadAndParseExcel();
    _updateStats(stats);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Excel uploaded! $totalStudentsPlaced students placed'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } finally {
    if (mounted) {
      setState(() => isUploading = false);
    }
  }
}

  Future<void> _addSampleData() async {
    setState(() => isLoading = true);
    final stats = await PlacementStatsService.addSampleData();
    _updateStats(stats);
    setState(() => isLoading = false);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sample data added!'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  Future<void> _exportToExcel() async {
    await PlacementStatsService.exportToExcel();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Excel file downloaded!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Placement Statistics'),
          backgroundColor: Colors.deepPurple.shade800,
          foregroundColor: Colors.white,
          actions: [
            IconButton(icon: const Icon(Icons.upload_file), onPressed: _uploadExcel),
            IconButton(icon: const Icon(Icons.download), onPressed: totalPlacedEntries > 0 ? _exportToExcel : null),
            IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
          ],
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Placement Statistics'),
        backgroundColor: Colors.deepPurple.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.upload_file), onPressed: _uploadExcel, tooltip: 'Upload Excel'),
          IconButton(icon: const Icon(Icons.download), onPressed: totalPlacedEntries > 0 ? _exportToExcel : null, tooltip: 'Export'),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData, tooltip: 'Refresh'),
        ],
      ),
      body: totalPlacedEntries == 0
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildStatsCards(),
                    const SizedBox(height: 24),
                    if (branchStats.isNotEmpty) _buildBranchStats(),
                    const SizedBox(height: 16),
                    if (companyStats.isNotEmpty) _buildCompanyStats(),
                    const SizedBox(height: 16),
                    if (placements.isNotEmpty) _buildRecentPlacements(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.upload_file, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            const Text('No Placement Data', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text('Upload an Excel file or add sample data', style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _uploadExcel,
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Upload Excel'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
                ),
                const SizedBox(width: 16),
                OutlinedButton.icon(
                  onPressed: _addSampleData,
                  icon: const Icon(Icons.data_usage),
                  label: const Text('Add Sample Data'),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  const Text('Excel Format Required:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    'Column 1: Student Name\n'
                    'Column 2: Company Name\n'
                    'Column 3: Package (LPA)\n'
                    'Column 4: Branch\n'
                    'Column 5: Number of Students\n'
                    'Column 6: Placed Date',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCards() {
    return Row(
      children: [
        Expanded(child: _buildStatCard('Students Placed', '$totalStudentsPlaced', Colors.green, Icons.people)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard('Placements', '$totalPlacedEntries', Colors.blue, Icons.assignment_turned_in)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard('Highest Package', '${highestPackage.toStringAsFixed(1)} LPA', Colors.orange, Icons.trending_up)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard('Average Package', '${averagePackage.toStringAsFixed(1)} LPA', Colors.purple, Icons.show_chart)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(0.1), color.withOpacity(0.05)]),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
            Text(title, style: TextStyle(fontSize: 9, color: Colors.grey.shade600), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildBranchStats() {
    final entries = branchStats.entries.toList();
    entries.sort((a, b) => (b.value['students'] as num).compareTo(a.value['students'] as num));
    
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Branch-wise Placement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...entries.map((entry) {
              final count = (entry.value['count'] as num).toInt();
              final students = (entry.value['students'] as num).toInt();
              final percentage = totalStudentsPlaced > 0 ? (students / totalStudentsPlaced * 100).toStringAsFixed(1) : '0';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text('$students students ($percentage%)', style: TextStyle(color: Colors.green.shade700)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: totalStudentsPlaced > 0 ? students / totalStudentsPlaced : 0,
                      backgroundColor: Colors.grey.shade200,
                      color: Colors.green,
                      minHeight: 6,
                    ),
                    const SizedBox(height: 4),
                    Text('$count placement entries', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanyStats() {
    final entries = companyStats.entries.toList();
    entries.sort((a, b) => (b.value['students'] as num).compareTo(a.value['students'] as num));
    final top5 = entries.take(5).toList();
    
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Top Hiring Companies', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...List.generate(top5.length, (index) {
              final entry = top5[index];
              final students = (entry.value['students'] as num).toInt();
              final count = (entry.value['count'] as num).toInt();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(color: Colors.deepPurple.shade100, borderRadius: BorderRadius.circular(14)),
                      child: Center(child: Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w500)),
                          Text('$count placements', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                      child: Text('$students students', style: const TextStyle(color: Colors.green, fontSize: 12)),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentPlacements() {
    final recent = placements.take(10).toList();
    
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recent Placements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: ListView.separated(
                itemCount: recent.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final p = recent[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.deepPurple.shade100,
                      radius: 18,
                      child: Text(p.studentName[0].toUpperCase()),
                    ),
                    title: Text(p.studentName, style: const TextStyle(fontSize: 14)),
                    subtitle: Text('${p.companyName} - ${p.package.toStringAsFixed(1)} LPA', style: const TextStyle(fontSize: 12)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('${p.numberOfStudents} students', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        Text(p.branch, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}