import 'package:excel/excel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:html' as html;
import 'dart:typed_data';

class PlacementRecord {
  final String studentName;
  final String companyName;
  final double package;
  final String branch;
  final int numberOfStudents;
  final String placedDate;
  
  PlacementRecord({
    required this.studentName,
    required this.companyName,
    required this.package,
    required this.branch,
    required this.numberOfStudents,
    required this.placedDate,
  });
}

class PlacementStatsService {
  static List<PlacementRecord> placements = [];
  
  // Upload and parse Excel file - Fixed version
  static Future<Map<String, dynamic>> uploadAndParseExcel() async {
    try {
      final completer = _Completer<Map<String, dynamic>>();
      
      // Create file input
      final html.FileUploadInputElement uploadInput = html.FileUploadInputElement();
      uploadInput.accept = '.xlsx,.xls';
      uploadInput.multiple = false;
      
      // Handle file selection
      uploadInput.onChange.listen((event) {
        final files = uploadInput.files;
        if (files == null || files.isEmpty) {
          completer.complete(_calculateStats());
          return;
        }
        
        final file = files[0];
        final reader = html.FileReader();
        
        reader.onLoadEnd.listen((loadEvent) async {
          try {
            final bytes = reader.result as Uint8List;
            final excel = Excel.decodeBytes(bytes);
            
            final sheet = excel.tables[excel.tables.keys.first];
            placements.clear();
            
            int rowIndex = 0;
            for (var row in sheet!.rows) {
              rowIndex++;
              if (rowIndex == 1) continue; // Skip header row
              
              if (row.isNotEmpty && row.length >= 3) {
                try {
                  final studentName = row[0]?.value?.toString()?.trim() ?? '';
                  final companyName = row[1]?.value?.toString()?.trim() ?? '';
                  final packageStr = row[2]?.value?.toString()?.trim() ?? '0';
                  final package = double.tryParse(packageStr.replaceAll('LPA', '').replaceAll('lpa', '').trim()) ?? 0;
                  final branch = row.length > 3 ? (row[3]?.value?.toString()?.trim() ?? 'General') : 'General';
                  final numberOfStudents = row.length > 4 ? (int.tryParse(row[4]?.value?.toString()?.trim() ?? '1') ?? 1) : 1;
                  final placedDate = row.length > 5 ? (row[5]?.value?.toString()?.trim() ?? DateTime.now().toString()) : DateTime.now().toString();
                  
                  if (studentName.isNotEmpty && companyName.isNotEmpty && package > 0) {
                    placements.add(PlacementRecord(
                      studentName: studentName,
                      companyName: companyName,
                      package: package,
                      branch: branch,
                      numberOfStudents: numberOfStudents,
                      placedDate: placedDate,
                    ));
                  }
                } catch (e) {
                  print('Error parsing row $rowIndex: $e');
                }
              }
            }
            
            print('Parsed ${placements.length} placements from Excel');
            
            if (placements.isNotEmpty) {
              await _saveToFirestore();
            }
            
            completer.complete(_calculateStats());
          } catch (e) {
            print('Error reading Excel file: $e');
            completer.complete(_calculateStats());
          }
        });
        
        reader.onError.listen((error) {
          print('FileReader error: $error');
          completer.complete(_calculateStats());
        });
        
        reader.readAsArrayBuffer(file);
      });
      
      uploadInput.click();
      return completer.future;
    } catch (e) {
      print('Upload error: $e');
      return _calculateStats();
    }
  }
  
  // Load placements from Firestore
  static Future<Map<String, dynamic>> loadFromFirestore() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('placementRecords')
          .get();
      
      placements = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        placements.add(PlacementRecord(
          studentName: data['studentName'] ?? '',
          companyName: data['companyName'] ?? '',
          package: (data['package'] ?? 0).toDouble(),
          branch: data['branch'] ?? '',
          numberOfStudents: data['numberOfStudents'] ?? 1,
          placedDate: data['placedDate'] ?? '',
        ));
      }
      
      print('Loaded ${placements.length} placements from Firestore');
      return _calculateStats();
    } catch (e) {
      print('Error loading from Firestore: $e');
      return _calculateStats();
    }
  }
  
  // Add sample data for testing
  static Future<Map<String, dynamic>> addSampleData() async {
    placements = [
      PlacementRecord(
        studentName: 'Rahul Sharma',
        companyName: 'Google',
        package: 45.0,
        branch: 'Computer Science',
        numberOfStudents: 15,
        placedDate: '2024-01-15',
      ),
      PlacementRecord(
        studentName: 'Priya Patel',
        companyName: 'Microsoft',
        package: 38.0,
        branch: 'Information Technology',
        numberOfStudents: 12,
        placedDate: '2024-01-20',
      ),
      PlacementRecord(
        studentName: 'Amit Kumar',
        companyName: 'Amazon',
        package: 32.0,
        branch: 'Electronics',
        numberOfStudents: 8,
        placedDate: '2024-02-01',
      ),
      PlacementRecord(
        studentName: 'Neha Gupta',
        companyName: 'Google',
        package: 44.0,
        branch: 'Computer Science',
        numberOfStudents: 15,
        placedDate: '2024-02-10',
      ),
      PlacementRecord(
        studentName: 'Vikram Singh',
        companyName: 'Microsoft',
        package: 36.0,
        branch: 'Information Technology',
        numberOfStudents: 12,
        placedDate: '2024-02-15',
      ),
    ];
    
    await _saveToFirestore();
    return _calculateStats();
  }
  
  static Future<void> _saveToFirestore() async {
    try {
      // Clear existing
      final existing = await FirebaseFirestore.instance.collection('placementRecords').get();
      for (var doc in existing.docs) {
        await doc.reference.delete();
      }
      
      // Add new records
      for (var record in placements) {
        await FirebaseFirestore.instance.collection('placementRecords').add({
          'studentName': record.studentName,
          'companyName': record.companyName,
          'package': record.package,
          'branch': record.branch,
          'numberOfStudents': record.numberOfStudents,
          'placedDate': record.placedDate,
        });
      }
      print('Saved ${placements.length} placements to Firestore');
    } catch (e) {
      print('Error saving to Firestore: $e');
    }
  }
  
  static Map<String, dynamic> _calculateStats() {
    if (placements.isEmpty) {
      return {
        'totalPlaced': 0,
        'totalStudentsPlaced': 0,
        'highestPackage': 0,
        'averagePackage': 0,
        'branchStats': {},
        'companyStats': {},
        'placements': [],
      };
    }
    
    final totalPlacedEntries = placements.length;
    int totalStudentsPlaced = 0;
    double highestPackage = 0;
    double sumPackages = 0;
    
    for (var p in placements) {
      totalStudentsPlaced += p.numberOfStudents;
      if (p.package > highestPackage) highestPackage = p.package;
      sumPackages += p.package;
    }
    final averagePackage = sumPackages / totalPlacedEntries;
    
    // Branch stats with student count
    final branchStats = <String, dynamic>{};
    for (var p in placements) {
      final branch = p.branch.isEmpty ? 'General' : p.branch;
      if (!branchStats.containsKey(branch)) {
        branchStats[branch] = {'count': 0, 'students': 0};
      }
      branchStats[branch]['count'] = branchStats[branch]['count'] + 1;
      branchStats[branch]['students'] = branchStats[branch]['students'] + p.numberOfStudents;
    }
    
    // Company stats with student count
    final companyStats = <String, dynamic>{};
    for (var p in placements) {
      if (!companyStats.containsKey(p.companyName)) {
        companyStats[p.companyName] = {'count': 0, 'students': 0};
      }
      companyStats[p.companyName]['count'] = companyStats[p.companyName]['count'] + 1;
      companyStats[p.companyName]['students'] = companyStats[p.companyName]['students'] + p.numberOfStudents;
    }
    
    return {
      'totalPlaced': totalPlacedEntries,
      'totalStudentsPlaced': totalStudentsPlaced,
      'highestPackage': highestPackage,
      'averagePackage': averagePackage,
      'branchStats': branchStats,
      'companyStats': companyStats,
      'placements': placements,
    };
  }
  
  static Future<void> exportToExcel() async {
    if (placements.isEmpty) return;
    
    var excel = Excel.createExcel();
    var sheet = excel['Placements'];
    
    sheet.appendRow([
      TextCellValue('Student Name'),
      TextCellValue('Company Name'),
      TextCellValue('Package (LPA)'),
      TextCellValue('Branch'),
      TextCellValue('Number of Students'),
      TextCellValue('Placed Date'),
    ]);
    
    for (var record in placements) {
      sheet.appendRow([
        TextCellValue(record.studentName),
        TextCellValue(record.companyName),
        TextCellValue(record.package.toString()),
        TextCellValue(record.branch),
        TextCellValue(record.numberOfStudents.toString()),
        TextCellValue(record.placedDate),
      ]);
    }
    
    final bytes = excel.save();
    if (bytes != null) {
      final blob = html.Blob([bytes], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', 'placement_data_${DateTime.now().millisecondsSinceEpoch}.xlsx')
        ..click();
      html.Url.revokeObjectUrl(url);
    }
  }
}

class _Completer<T> {
  T? _value;
  bool _isCompleted = false;
  List<void Function()> _listeners = [];
  
  void complete(T value) {
    _value = value;
    _isCompleted = true;
    for (var listener in _listeners) {
      listener();
    }
  }
  
  Future<T> get future {
    if (_isCompleted) {
      return Future.value(_value);
    }
    return Future.delayed(const Duration(milliseconds: 100), () {
      return Future.value(_value as T);
    });
  }
}