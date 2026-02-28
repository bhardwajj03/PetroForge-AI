import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/receipt.dart';
import '../models/report.dart';
import '../utils/constants.dart';

class ImportResult {
  final List<Receipt> receipts;
  final int skipped;
  ImportResult({required this.receipts, this.skipped = 0});
}

class ApiService {
  static String get _base => AppConstants.apiBaseUrl;

  // ─── Receipts ───

  Future<Receipt> uploadReceipt({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  }) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$_base/receipts/upload'),
    );

    if (kIsWeb && fileBytes != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
      ));
    } else if (filePath != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        filePath,
      ));
    } else {
      throw Exception('No file data provided');
    }

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception('Upload failed: ${response.body}');
    }

    return Receipt.fromJson(jsonDecode(response.body));
  }

  Future<ImportResult> importCsv({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  }) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$_base/receipts/import-csv'),
    );

    if (kIsWeb && fileBytes != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
      ));
    } else if (filePath != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        filePath,
      ));
    } else {
      throw Exception('No file data provided');
    }

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception('Import failed: ${response.body}');
    }

    final result = jsonDecode(response.body);
    final List<dynamic> data = result['imported'];
    final int skipped = result['skipped'] ?? 0;
    return ImportResult(
      receipts: data.map((r) => Receipt.fromJson(r)).toList(),
      skipped: skipped,
    );
  }

  Future<ImportResult> importJson({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  }) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$_base/receipts/import-json'),
    );

    if (kIsWeb && fileBytes != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
      ));
    } else if (filePath != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        filePath,
      ));
    } else {
      throw Exception('No file data provided');
    }

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception('Import failed: ${response.body}');
    }

    final result = jsonDecode(response.body);
    final List<dynamic> data = result['imported'];
    final int skipped = result['skipped'] ?? 0;
    return ImportResult(
      receipts: data.map((r) => Receipt.fromJson(r)).toList(),
      skipped: skipped,
    );
  }

  Future<List<Receipt>> getReceipts({bool? unassigned, String? status}) async {
    var url = '$_base/receipts';
    final params = <String>[];
    if (unassigned == true) params.add('unassigned=true');
    if (status != null) params.add('status=$status');
    if (params.isNotEmpty) url += '?${params.join('&')}';
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('Failed to load receipts');
    }
    final List<dynamic> data = jsonDecode(response.body);
    return data.map((r) => Receipt.fromJson(r)).toList();
  }

  Future<Receipt> getReceipt(int id) async {
    final response = await http.get(Uri.parse('$_base/receipts/$id'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load receipt');
    }
    return Receipt.fromJson(jsonDecode(response.body));
  }

  Future<Receipt> updateReceipt(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$_base/receipts/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update receipt');
    }
    return Receipt.fromJson(jsonDecode(response.body));
  }

  Future<void> deleteReceipt(int id) async {
    final response = await http.delete(Uri.parse('$_base/receipts/$id'));
    if (response.statusCode != 200) {
      throw Exception('Failed to delete receipt');
    }
  }

  // ─── Reports ───

  Future<Report> createReport(String title) async {
    final response = await http.post(
      Uri.parse('$_base/reports'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'title': title}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to create report');
    }
    return Report.fromJson(jsonDecode(response.body));
  }

  Future<List<Report>> getReports() async {
    final response = await http.get(Uri.parse('$_base/reports'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load reports');
    }
    final List<dynamic> data = jsonDecode(response.body);
    return data.map((r) => Report.fromJson(r)).toList();
  }

  Future<Report> getReport(int id) async {
    final response = await http.get(Uri.parse('$_base/reports/$id'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load report');
    }
    return Report.fromJson(jsonDecode(response.body));
  }

  Future<Report> updateReport(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$_base/reports/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update report');
    }
    return Report.fromJson(jsonDecode(response.body));
  }

  String getExportPdfUrl(int reportId) =>
      '$_base/reports/$reportId/export/pdf';

  String getExportExcelUrl(int reportId) =>
      '$_base/reports/$reportId/export/xlsx';

  String getExportCsvUrl(int reportId) =>
      '$_base/reports/$reportId/export/csv';

  // ─── Dashboard ───

  Future<Map<String, dynamic>> getDashboardSummary() async {
    final response = await http.get(Uri.parse('$_base/dashboard/summary'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load dashboard');
    }
    return jsonDecode(response.body);
  }
}
