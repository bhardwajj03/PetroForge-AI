import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/receipt.dart';
import '../models/report.dart';
import '../providers/receipt_provider.dart';
import '../providers/report_provider.dart';
import '../utils/categories.dart';
import '../utils/constants.dart';

class ReportDetailScreen extends StatefulWidget {
  final int reportId;

  const ReportDetailScreen({super.key, required this.reportId});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  Report? _report;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    try {
      final report =
          await context.read<ReportProvider>().getReport(widget.reportId);
      setState(() {
        _report = report;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _addReceipts() async {
    try {
      final unassigned =
          await context.read<ReceiptProvider>().getUnassignedReceipts();

      if (unassigned.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No unassigned receipts available')),
        );
        return;
      }

      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.3,
          expand: false,
          builder: (_, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Select Receipts to Add',
                    style: Theme.of(ctx).textTheme.titleMedium),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: unassigned.length,
                  itemBuilder: (_, index) {
                    final r = unassigned[index];
                    return ListTile(
                      leading: SizedBox(
                        width: 40,
                        height: 40,
                        child: r.imagePath == 'csv_import.png'
                            ? Container(
                                color: Colors.green.shade50,
                                child: Icon(Icons.description,
                                    color: Colors.green.shade400, size: 20),
                              )
                            : Image.network(
                                '${AppConstants.uploadsBaseUrl}/${r.imagePath}',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.receipt),
                              ),
                      ),
                      title: Text(r.merchant ?? 'Unknown'),
                      subtitle: Text(r.date ?? 'No date'),
                      trailing: Text(
                        r.amount != null
                            ? 'AED ${r.amount!.toStringAsFixed(2)}'
                            : '--',
                      ),
                      onTap: () async {
                        try {
                          await context
                              .read<ReceiptProvider>()
                              .updateReceipt(r.id, {
                            'report_id': widget.reportId,
                          });
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          _loadReport();
                        } catch (e) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading receipts: $e')),
      );
    }
  }

  Future<void> _removeReceipt(Receipt receipt) async {
    try {
      await context.read<ReceiptProvider>().updateReceipt(receipt.id, {
        'report_id': null,
      });
      _loadReport();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _approveReceipt(Receipt receipt) async {
    try {
      await context.read<ReceiptProvider>().updateReceipt(receipt.id, {
        'status': 'Approved',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${receipt.merchant ?? "Receipt"} approved!'),
          backgroundColor: Colors.green,
        ),
      );
      _loadReport();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _approveAll() async {
    final drafts = _report!.receipts.where((r) => r.status != 'Approved' && r.status != 'Reimbursed').toList();
    if (drafts.isEmpty) return;

    try {
      for (final r in drafts) {
        await context.read<ReceiptProvider>().updateReceipt(r.id, {
          'status': 'Approved',
        });
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${drafts.length} receipts approved!'),
          backgroundColor: Colors.green,
        ),
      );
      _loadReport();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _reviewReceipt(Receipt receipt) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _ReviewBottomSheet(
        receipt: receipt,
        onSaved: () {
          Navigator.pop(ctx);
          _loadReport();
        },
      ),
    );
  }

  Future<void> _exportPdf() async {
    final url =
        context.read<ReportProvider>().getExportPdfUrl(widget.reportId);
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _exportExcel() async {
    final url =
        context.read<ReportProvider>().getExportExcelUrl(widget.reportId);
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _exportCsv() async {
    final url =
        context.read<ReportProvider>().getExportCsvUrl(widget.reportId);
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Report')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_report == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Report')),
        body: const Center(child: Text('Report not found')),
      );
    }

    final total = _report!.receipts.fold<double>(
        0, (sum, r) => sum + (r.amount ?? 0));
    final pendingCount =
        _report!.receipts.where((r) => r.status != 'Approved' && r.status != 'Reimbursed').length;
    final approvedCount =
        _report!.receipts.where((r) => r.status == 'Approved').length;

    return Scaffold(
      appBar: AppBar(
        title: Text(_report!.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReport,
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary card
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text('Total',
                              style: theme.textTheme.labelMedium),
                          const SizedBox(height: 4),
                          Text('AED ${total.toStringAsFixed(2)}',
                              style:
                                  theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              )),
                        ],
                      ),
                      Column(
                        children: [
                          Text('Receipts',
                              style: theme.textTheme.labelMedium),
                          const SizedBox(height: 4),
                          Text('${_report!.receipts.length}',
                              style: theme.textTheme.headlineSmall),
                        ],
                      ),
                      Column(
                        children: [
                          Text('Status',
                              style: theme.textTheme.labelMedium),
                          const SizedBox(height: 4),
                          Chip(
                            label: Text(_report!.status.toUpperCase()),
                            backgroundColor:
                                _report!.status == 'submitted'
                                    ? Colors.green.shade100
                                    : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Pending vs Approved counts
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _statusChip('Pending', pendingCount, Colors.orange),
                      const SizedBox(width: 12),
                      _statusChip(
                          'Approved', approvedCount, Colors.green),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Receipts header with Add + Approve All
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('Receipts', style: theme.textTheme.titleMedium),
                const Spacer(),
                if (pendingCount > 0)
                  TextButton.icon(
                    onPressed: _approveAll,
                    icon: const Icon(Icons.check_circle, size: 18),
                    label: const Text('Approve All'),
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.green),
                  ),
                TextButton.icon(
                  onPressed: _addReceipts,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),

          // Receipt list
          Expanded(
            child: _report!.receipts.isEmpty
                ? Center(
                    child: Text('No receipts added yet',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.outline,
                        )),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _report!.receipts.length,
                    itemBuilder: (_, index) {
                      final r = _report!.receipts[index];
                      return _buildReceiptCard(r, index, theme);
                    },
                  ),
          ),

          // Export buttons
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        _report!.receipts.isEmpty ? null : _exportPdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('PDF'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed:
                        _report!.receipts.isEmpty ? null : _exportExcel,
                    icon: const Icon(Icons.table_chart),
                    label: const Text('Excel'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        _report!.receipts.isEmpty ? null : _exportCsv,
                    icon: const Icon(Icons.file_download),
                    label: const Text('CSV'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text('$count $label',
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildReceiptCard(Receipt r, int index, ThemeData theme) {
    final statusColor = ReceiptStatuses.colorFor(r.status);
    final catColor = Categories.colorFor(r.category);
    final isApproved = r.status == 'Approved' || r.status == 'Reimbursed';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: index, merchant, amount
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text('${index + 1}',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onPrimaryContainer)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    r.merchant ?? 'Unknown Merchant',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  r.amount != null
                      ? 'AED ${r.amount!.toStringAsFixed(2)}'
                      : '--',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Detail row: date, category, payment, status
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (r.date != null)
                  _infoChip(Icons.calendar_today, r.date!, theme),
                _colorChip(r.category, catColor),
                _infoChip(Icons.payment, r.paymentMethod, theme),
                _colorChip(r.status, statusColor),
              ],
            ),

            // Description
            if (r.description != null && r.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                r.description!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            // Approval warning
            if (r.needsApproval) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.warning_amber,
                      size: 14, color: Colors.red.shade600),
                  const SizedBox(width: 4),
                  Text('Exceeds approval threshold',
                      style: TextStyle(
                          fontSize: 11, color: Colors.red.shade600)),
                ],
              ),
            ],

            const SizedBox(height: 8),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Review / Edit button
                SizedBox(
                  height: 32,
                  child: OutlinedButton.icon(
                    onPressed: () => _reviewReceipt(r),
                    icon: Icon(isApproved ? Icons.edit : Icons.visibility,
                        size: 16),
                    label: Text(isApproved ? 'Edit' : 'Review'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          isApproved ? Colors.orange : Colors.blue,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Approve button (only for Draft)
                if (!isApproved)
                  SizedBox(
                    height: 32,
                    child: FilledButton.icon(
                      onPressed: () => _approveReceipt(r),
                      icon: const Icon(Icons.check_circle, size: 16),
                      label: const Text('Approve'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),

                if (!isApproved) const SizedBox(width: 8),

                // Remove button
                SizedBox(
                  height: 32,
                  child: TextButton.icon(
                    onPressed: () => _removeReceipt(r),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Remove'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String text, ThemeData theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: theme.colorScheme.outline),
        const SizedBox(width: 3),
        Text(text,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.outline)),
      ],
    );
  }

  Widget _colorChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w500)),
    );
  }
}

/// Bottom sheet for reviewing/editing a receipt's full data.
class _ReviewBottomSheet extends StatefulWidget {
  final Receipt receipt;
  final VoidCallback onSaved;

  const _ReviewBottomSheet({required this.receipt, required this.onSaved});

  @override
  State<_ReviewBottomSheet> createState() => _ReviewBottomSheetState();
}

class _ReviewBottomSheetState extends State<_ReviewBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _merchantCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _descCtrl;
  late String _category;
  late String _paymentMethod;
  late String _status;
  late String? _date;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.receipt;
    _merchantCtrl = TextEditingController(text: r.merchant ?? '');
    _amountCtrl =
        TextEditingController(text: r.amount?.toStringAsFixed(2) ?? '');
    _descCtrl = TextEditingController(text: r.description ?? '');
    _category = r.category;
    _paymentMethod = r.paymentMethod;
    _status = r.status;
    _date = r.date;
  }

  @override
  void dispose() {
    _merchantCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _date != null ? DateTime.tryParse(_date!) ?? now : now,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _date =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _save({bool approve = false}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final data = <String, dynamic>{
        'merchant': _merchantCtrl.text,
        'amount': double.tryParse(_amountCtrl.text),
        'date': _date,
        'category': _category,
        'payment_method': _paymentMethod,
        'description': _descCtrl.text,
        'edited': true,
      };

      if (approve) {
        // Keep in report, set Approved
        data['status'] = 'Approved';
      } else {
        // Edit = send back to Pending, remove from report
        data['status'] = 'Pending';
        data['report_id'] = null;
      }

      await context
          .read<ReceiptProvider>()
          .updateReceipt(widget.receipt.id, data);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approve
              ? 'Receipt approved!'
              : 'Receipt edited and sent back for review'),
          backgroundColor: approve ? Colors.green : Colors.orange,
        ),
      );
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Save failed: $e'),
            backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canApprove = _status != 'Approved' && _status != 'Reimbursed';

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scrollController) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            controller: scrollController,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Row(
                children: [
                  const Icon(Icons.edit_note, size: 24),
                  const SizedBox(width: 8),
                  Text('Review Receipt',
                      style: theme.textTheme.titleLarge),
                  const Spacer(),
                  if (widget.receipt.receiptId != null)
                    Chip(
                      label: Text(widget.receipt.receiptId!),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 20),

              // Merchant
              TextFormField(
                controller: _merchantCtrl,
                decoration: const InputDecoration(
                  labelText: 'Merchant',
                  prefixIcon: Icon(Icons.store),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),

              // Amount
              TextFormField(
                controller: _amountCtrl,
                decoration: const InputDecoration(
                  labelText: 'Amount (AED)',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 14),

              // Date
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    prefixIcon: Icon(Icons.calendar_today),
                    border: OutlineInputBorder(),
                  ),
                  child: Text(_date ?? 'Select date'),
                ),
              ),
              const SizedBox(height: 14),

              // Category
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                ),
                items: Categories.all
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _category = val);
                },
              ),
              const SizedBox(height: 14),

              // Payment Method
              DropdownButtonFormField<String>(
                initialValue: _paymentMethod,
                decoration: const InputDecoration(
                  labelText: 'Payment Method',
                  prefixIcon: Icon(Icons.payment),
                  border: OutlineInputBorder(),
                ),
                items: PaymentMethods.all
                    .map(
                        (m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _paymentMethod = val);
                },
              ),
              const SizedBox(height: 14),

              // Description
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.notes),
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              // Action buttons
              Row(
                children: [
                  // Edit & Send Back button
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSaving ? null : () => _save(),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2))
                          : const Icon(Icons.edit),
                      label: const Text('Edit & Send Back'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  if (canApprove) ...[
                    const SizedBox(width: 12),
                    // Approve & Save button
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => _save(approve: true),
                        icon: const Icon(Icons.check_circle),
                        label: const Text('Approve & Save'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
