import 'package:flutter/material.dart';
import '../models/receipt.dart';
import '../utils/categories.dart';
import '../utils/constants.dart';
import '../screens/receipt_detail_screen.dart';
import 'approve_dialog.dart';

class ReceiptCard extends StatelessWidget {
  final Receipt receipt;
  final VoidCallback? onChanged;

  const ReceiptCard({super.key, required this.receipt, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catColor = Categories.colorFor(receipt.category);
    final statusColor = ReceiptStatuses.colorFor(receipt.status);
    final canApprove = receipt.status != 'Approved' && receipt.status != 'Reimbursed';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Main row
            InkWell(
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ReceiptDetailScreen(receiptId: receipt.id),
                  ),
                );
                onChanged?.call();
              },
              child: Row(
                children: [
                  // Thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: receipt.imagePath == 'csv_import.png' ||
                              receipt.imagePath == 'json_import.png'
                          ? Container(
                              color: receipt.imagePath == 'json_import.png'
                                  ? Colors.blue.shade50
                                  : Colors.green.shade50,
                              child: Icon(
                                  receipt.imagePath == 'json_import.png'
                                      ? Icons.data_object
                                      : Icons.description,
                                  color: receipt.imagePath == 'json_import.png'
                                      ? Colors.blue.shade400
                                      : Colors.green.shade400),
                            )
                          : Image.network(
                              '${AppConstants.uploadsBaseUrl}/${receipt.imagePath}',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: theme.colorScheme.surfaceContainerHighest,
                                child: Icon(Icons.receipt,
                                    color: theme.colorScheme.outline),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                receipt.merchant ?? 'Unknown Merchant',
                                style: theme.textTheme.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (receipt.needsApproval)
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Icon(Icons.warning_amber,
                                    size: 16, color: Colors.red.shade600),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            if (receipt.date != null)
                              Text(receipt.date!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.outline)),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: catColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(receipt.category,
                                  style: theme.textTheme.labelSmall
                                      ?.copyWith(color: catColor)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(receipt.status,
                                  style: theme.textTheme.labelSmall
                                      ?.copyWith(color: statusColor)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Amount
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        receipt.amount != null
                            ? 'AED ${receipt.amount!.toStringAsFixed(2)}'
                            : '--',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(receipt.paymentMethod,
                          style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.outline)),
                    ],
                  ),
                ],
              ),
            ),

            // Action buttons for Draft receipts
            if (canApprove) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    height: 30,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ReceiptDetailScreen(receiptId: receipt.id),
                          ),
                        );
                        onChanged?.call();
                      },
                      icon: const Icon(Icons.visibility, size: 14),
                      label: const Text('Review'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 30,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final approved =
                            await showApproveDialog(context, receipt);
                        if (approved) onChanged?.call();
                      },
                      icon: const Icon(Icons.check_circle, size: 14),
                      label: const Text('Approve'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
