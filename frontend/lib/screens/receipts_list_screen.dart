import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/receipt_provider.dart';
import '../widgets/receipt_card.dart';
import 'upload_screen.dart';

class ReceiptsListScreen extends StatefulWidget {
  const ReceiptsListScreen({super.key});

  @override
  State<ReceiptsListScreen> createState() => _ReceiptsListScreenState();
}

class _ReceiptsListScreenState extends State<ReceiptsListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<ReceiptProvider>().loadReceipts(unassigned: true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipts'),
        centerTitle: true,
      ),
      body: Consumer<ReceiptProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.receipts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.receipts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48,
                       color: Theme.of(context).colorScheme.error),
                  const SizedBox(height: 16),
                  Text('Failed to load receipts',
                       style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => provider.loadReceipts(unassigned: true),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (provider.receipts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 80,
                       color: Theme.of(context).colorScheme.outline),
                  const SizedBox(height: 16),
                  Text('No receipts to review',
                       style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text('Upload a receipt or CSV to get started',
                       style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                         color: Theme.of(context).colorScheme.outline,
                       )),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => provider.loadReceipts(unassigned: true),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.receipts.length,
              itemBuilder: (context, index) {
                return ReceiptCard(
                  receipt: provider.receipts[index],
                  onChanged: () => provider.loadReceipts(unassigned: true),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'receipts_fab',
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const UploadScreen()),
          );
          if (context.mounted) {
            context.read<ReceiptProvider>().loadReceipts(unassigned: true);
          }
        },
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Add Receipt'),
      ),
    );
  }
}
