import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/report_provider.dart';
import 'report_detail_screen.dart';

class ReportsListScreen extends StatefulWidget {
  const ReportsListScreen({super.key});

  @override
  State<ReportsListScreen> createState() => _ReportsListScreenState();
}

class _ReportsListScreenState extends State<ReportsListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<ReportProvider>().loadReports());
  }

  void _createReport() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Expense Report'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Report Title',
            hintText: 'e.g., February Travel',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              try {
                final report = await context
                    .read<ReportProvider>()
                    .createReport(controller.text.trim());
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReportDetailScreen(reportId: report.id),
                  ),
                );
              } catch (e) {
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        centerTitle: true,
      ),
      body: Consumer<ReportProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.reports.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.reports.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assignment, size: 80,
                       color: theme.colorScheme.outline),
                  const SizedBox(height: 16),
                  Text('No reports yet',
                       style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text('Create a report to group your receipts',
                       style: theme.textTheme.bodyMedium?.copyWith(
                         color: theme.colorScheme.outline,
                       )),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => provider.loadReports(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.reports.length,
              itemBuilder: (context, index) {
                final report = provider.reports[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: report.status == 'submitted'
                          ? Colors.green.shade100
                          : theme.colorScheme.primaryContainer,
                      child: Icon(
                        report.status == 'submitted'
                            ? Icons.check
                            : Icons.edit_document,
                        color: report.status == 'submitted'
                            ? Colors.green
                            : theme.colorScheme.primary,
                      ),
                    ),
                    title: Text(report.title),
                    subtitle: Text(
                      '${report.receipts.length} receipts  |  ${report.status.toUpperCase()}',
                    ),
                    trailing: Text(
                      'AED ${report.totalAmount.toStringAsFixed(2)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ReportDetailScreen(reportId: report.id),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'reports_fab',
        onPressed: _createReport,
        icon: const Icon(Icons.add),
        label: const Text('New Report'),
      ),
    );
  }
}
