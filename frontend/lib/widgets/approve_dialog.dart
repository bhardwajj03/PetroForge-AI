import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/receipt.dart';
import '../models/report.dart';
import '../providers/receipt_provider.dart';
import '../providers/report_provider.dart';

/// Shows a dialog asking which report to assign the receipt to on approval.
/// Returns true if the receipt was approved and assigned, false otherwise.
Future<bool> showApproveDialog(BuildContext context, Receipt receipt) async {
  final reportProvider = context.read<ReportProvider>();

  // Load existing reports
  await reportProvider.loadReports();
  final reports = reportProvider.reports;

  if (!context.mounted) return false;

  final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final autoName = 'Expenses $todayStr';

  final result = await showDialog<_ApproveResult>(
    context: context,
    builder: (ctx) => _ApproveReportDialog(
      reports: reports,
      autoReportName: autoName,
    ),
  );

  if (result == null) return false;

  try {
    int reportId;

    if (result.reportId != null) {
      // Use existing report
      reportId = result.reportId!;
    } else {
      // Create new report with today's date (or auto name)
      final newReport = await reportProvider.createReport(result.newReportName ?? autoName);
      reportId = newReport.id;
    }

    // Approve receipt and assign to report
    await context.read<ReceiptProvider>().updateReceipt(receipt.id, {
      'status': 'Approved',
      'report_id': reportId,
    });

    if (!context.mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${receipt.merchant ?? "Receipt"} approved and added to report!'),
        backgroundColor: Colors.green,
      ),
    );
    return true;
  } catch (e) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
    );
    return false;
  }
}

/// Approves multiple receipts at once, assigning them to the chosen report.
Future<bool> showApproveAllDialog(BuildContext context, List<Receipt> drafts) async {
  if (drafts.isEmpty) return false;

  final reportProvider = context.read<ReportProvider>();
  await reportProvider.loadReports();
  final reports = reportProvider.reports;

  if (!context.mounted) return false;

  final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final autoName = 'Expenses $todayStr';

  final result = await showDialog<_ApproveResult>(
    context: context,
    builder: (ctx) => _ApproveReportDialog(
      reports: reports,
      autoReportName: autoName,
      receiptCount: drafts.length,
    ),
  );

  if (result == null) return false;

  try {
    int reportId;

    if (result.reportId != null) {
      reportId = result.reportId!;
    } else {
      final newReport = await reportProvider.createReport(result.newReportName ?? autoName);
      reportId = newReport.id;
    }

    final provider = context.read<ReceiptProvider>();
    for (final r in drafts) {
      await provider.updateReceipt(r.id, {
        'status': 'Approved',
        'report_id': reportId,
      });
    }

    if (!context.mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${drafts.length} receipts approved and added to report!'),
        backgroundColor: Colors.green,
      ),
    );
    return true;
  } catch (e) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
    );
    return false;
  }
}

class _ApproveResult {
  final int? reportId;
  final String? newReportName;
  _ApproveResult({this.reportId, this.newReportName});
}

class _ApproveReportDialog extends StatefulWidget {
  final List<Report> reports;
  final String autoReportName;
  final int receiptCount;

  const _ApproveReportDialog({
    required this.reports,
    required this.autoReportName,
    this.receiptCount = 1,
  });

  @override
  State<_ApproveReportDialog> createState() => _ApproveReportDialogState();
}

class _ApproveReportDialogState extends State<_ApproveReportDialog> {
  int? _selectedReportId;
  bool _createNew = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.receiptCount > 1
                  ? 'Approve ${widget.receiptCount} Receipts'
                  : 'Approve Receipt',
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Assign to which report?',
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),

            // Auto-create option
            ListTile(
              leading: Icon(
                _createNew ? Icons.radio_button_checked : Icons.radio_button_off,
                color: _createNew ? Colors.teal : null,
              ),
              title: Text(widget.autoReportName),
              subtitle: const Text('Create new report'),
              selected: _createNew,
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: () => setState(() {
                _createNew = true;
                _selectedReportId = null;
              }),
            ),

            if (widget.reports.isNotEmpty) ...[
              const Divider(),
              Text('Or add to existing:',
                  style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.outline)),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.reports.length,
                  itemBuilder: (_, i) {
                    final r = widget.reports[i];
                    final isSelected = !_createNew && _selectedReportId == r.id;
                    return ListTile(
                      leading: Icon(
                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: isSelected ? Colors.teal : null,
                      ),
                      title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                          '${r.receipts.length} receipts | AED ${r.totalAmount.toStringAsFixed(2)}'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      onTap: () => setState(() {
                        _createNew = false;
                        _selectedReportId = r.id;
                      }),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(
              context,
              _ApproveResult(
                reportId: _createNew ? null : _selectedReportId,
                newReportName: _createNew ? widget.autoReportName : null,
              ),
            );
          },
          icon: const Icon(Icons.check),
          label: const Text('Approve'),
          style: FilledButton.styleFrom(backgroundColor: Colors.green),
        ),
      ],
    );
  }
}
