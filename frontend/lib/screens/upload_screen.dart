import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/receipt_provider.dart';
import 'receipt_detail_screen.dart';

enum _FileType { image, csv, json }

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  String? _fileName;
  String? _filePath;
  Uint8List? _fileBytes;
  bool _isUploading = false;
  _FileType _fileType = _FileType.image;

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      setState(() {
        _fileName = file.name;
        _filePath = kIsWeb ? null : file.path;
        _fileBytes = file.bytes;
        _fileType = _FileType.image;
      });
    }
  }

  Future<void> _pickCsv() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      setState(() {
        _fileName = file.name;
        _filePath = kIsWeb ? null : file.path;
        _fileBytes = file.bytes;
        _fileType = _FileType.csv;
      });
    }
  }

  Future<void> _pickJson() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      setState(() {
        _fileName = file.name;
        _filePath = kIsWeb ? null : file.path;
        _fileBytes = file.bytes;
        _fileType = _FileType.json;
      });
    }
  }

  Future<void> _takePhoto() async {
    if (kIsWeb) return;
    final picker = ImagePicker();
    final photo = await picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      setState(() {
        _fileName = photo.name;
        _filePath = photo.path;
        _fileBytes = null;
        _fileType = _FileType.image;
      });
    }
  }

  Future<void> _upload() async {
    if (_fileName == null) return;

    setState(() => _isUploading = true);

    try {
      final provider = context.read<ReceiptProvider>();

      if (_fileType == _FileType.csv || _fileType == _FileType.json) {
        final result = _fileType == _FileType.csv
            ? await provider.importCsv(
                filePath: _filePath,
                fileBytes: _fileBytes,
                fileName: _fileName!,
              )
            : await provider.importJson(
                filePath: _filePath,
                fileBytes: _fileBytes,
                fileName: _fileName!,
              );

        if (!mounted) return;
        final format = _fileType == _FileType.csv ? 'CSV' : 'JSON';
        await _showImportResultDialog(
          context,
          imported: result.receipts.length,
          skipped: result.skipped,
          format: format,
        );
        if (!mounted) return;
        Navigator.of(context).pop();
      } else {
        final receipt = await provider.uploadReceipt(
          filePath: _filePath,
          fileBytes: _fileBytes,
          fileName: _fileName!,
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              receipt.ocrEngine != null
                  ? 'Receipt scanned with ${receipt.ocrEngine}!'
                  : 'Receipt saved. OCR failed - please enter details manually.',
            ),
            backgroundColor: receipt.ocrEngine != null ? Colors.green : Colors.orange,
          ),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ReceiptDetailScreen(receiptId: receipt.id),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _showImportResultDialog(
    BuildContext context, {
    required int imported,
    required int skipped,
    required String format,
  }) async {
    final allDuplicates = imported == 0 && skipped > 0;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          allDuplicates ? Icons.info_outline : Icons.check_circle,
          color: allDuplicates ? Colors.orange : Colors.green,
          size: 48,
        ),
        title: Text(allDuplicates ? 'No New Receipts' : 'Import Complete'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imported > 0)
              Row(
                children: [
                  const Icon(Icons.add_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Text('$imported new receipt${imported == 1 ? '' : 's'} imported from $format'),
                ],
              ),
            if (skipped > 0) ...[
              if (imported > 0) const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.content_copy, color: Colors.orange, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$skipped duplicate${skipped == 1 ? '' : 's'} skipped (already exist)',
                    ),
                  ),
                ],
              ),
            ],
            if (allDuplicates) ...[
              const SizedBox(height: 12),
              Text(
                'All receipts in this file have already been imported.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDataFile = _fileType == _FileType.csv || _fileType == _FileType.json;

    return Scaffold(
      appBar: AppBar(title: const Text('Upload Receipt')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Preview area
            Expanded(
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: isDataFile && _fileName != null
                    ? _buildDataFilePreview(theme)
                    : _fileBytes != null
                        ? Image.memory(_fileBytes!, fit: BoxFit.contain)
                        : _buildPlaceholder(theme),
              ),
            ),
            const SizedBox(height: 16),

            // File picker buttons
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isUploading ? null : _pickImage,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Image'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _isUploading ? null : _pickCsv,
                    icon: const Icon(Icons.file_upload),
                    label: const Text('CSV'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _isUploading ? null : _pickJson,
                    icon: const Icon(Icons.data_object),
                    label: const Text('JSON'),
                  ),
                ),
                if (!kIsWeb) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isUploading ? null : _takePhoto,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Camera'),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            // Upload button
            if (_fileName != null)
              FilledButton.icon(
                onPressed: _isUploading ? null : _upload,
                icon: _isUploading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Icon(isDataFile ? Icons.file_download_done : Icons.cloud_upload),
                label: Text(_isUploading
                    ? (isDataFile ? 'Importing...' : 'Scanning...')
                    : (_fileType == _FileType.csv
                        ? 'Import CSV'
                        : _fileType == _FileType.json
                            ? 'Import JSON'
                            : 'Upload & Scan')),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataFilePreview(ThemeData theme) {
    final isJson = _fileType == _FileType.json;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isJson ? Icons.data_object : Icons.description,
            size: 80,
            color: isJson ? Colors.blue.shade400 : Colors.green.shade400,
          ),
          const SizedBox(height: 16),
          Text(_fileName!, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            isJson ? 'JSON file ready to import' : 'CSV file ready to import',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 4),
          Text(
            'Receipts will be created from each entry',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long, size: 80, color: theme.colorScheme.outline),
          const SizedBox(height: 16),
          Text(
            'Select a receipt file to upload',
            style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 8),
          Text(
            'Images: JPG, PNG  |  Data: CSV, JSON',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }
}
