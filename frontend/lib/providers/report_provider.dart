import 'package:flutter/foundation.dart';
import '../models/report.dart';
import '../services/api_service.dart';

class ReportProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  List<Report> _reports = [];
  bool _isLoading = false;
  String? _error;

  List<Report> get reports => _reports;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadReports() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _reports = await _api.getReports();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<Report> createReport(String title) async {
    try {
      final report = await _api.createReport(title);
      _reports.insert(0, report);
      notifyListeners();
      return report;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<Report> getReport(int id) async {
    return _api.getReport(id);
  }

  Future<void> refreshReport(int id) async {
    try {
      final updated = await _api.getReport(id);
      final index = _reports.indexWhere((r) => r.id == id);
      if (index != -1) {
        _reports[index] = updated;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  String getExportPdfUrl(int reportId) => _api.getExportPdfUrl(reportId);
  String getExportExcelUrl(int reportId) => _api.getExportExcelUrl(reportId);
  String getExportCsvUrl(int reportId) => _api.getExportCsvUrl(reportId);
}
