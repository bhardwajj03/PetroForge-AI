import 'package:flutter/foundation.dart';
import '../models/receipt.dart';
import '../services/api_service.dart';

export '../services/api_service.dart' show ImportResult;

class ReceiptProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  List<Receipt> _receipts = [];
  bool _isLoading = false;
  String? _error;

  List<Receipt> get receipts => _receipts;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadReceipts({String? status, bool? unassigned}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _receipts = await _api.getReceipts(status: status, unassigned: unassigned);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<Receipt> uploadReceipt({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final receipt = await _api.uploadReceipt(
        filePath: filePath,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      _receipts.insert(0, receipt);
      _isLoading = false;
      notifyListeners();
      return receipt;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<ImportResult> importCsv({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.importCsv(
        filePath: filePath,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      _receipts.insertAll(0, result.receipts);
      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<ImportResult> importJson({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.importJson(
        filePath: filePath,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      _receipts.insertAll(0, result.receipts);
      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateReceipt(int id, Map<String, dynamic> data) async {
    try {
      final updated = await _api.updateReceipt(id, data);
      final index = _receipts.indexWhere((r) => r.id == id);
      if (index != -1) {
        _receipts[index] = updated;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteReceipt(int id) async {
    try {
      await _api.deleteReceipt(id);
      _receipts.removeWhere((r) => r.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<List<Receipt>> getUnassignedReceipts() async {
    return _api.getReceipts(unassigned: true);
  }
}
