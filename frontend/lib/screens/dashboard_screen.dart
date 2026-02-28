import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/api_service.dart';
import '../utils/categories.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _data;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService().getDashboardSummary();
      setState(() {
        _data = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PetroForge AI'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboard,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDashboard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Summary cards
                    _buildSummaryCards(theme),
                    const SizedBox(height: 16),

                    // Status breakdown
                    _buildStatusBreakdown(theme),
                    const SizedBox(height: 24),

                    // Pie chart
                    _buildCategoryChart(theme),
                    const SizedBox(height: 24),

                    // Bar chart
                    _buildMonthlyChart(theme),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryCards(ThemeData theme) {
    final totalSpent = (_data?['total_spent'] ?? 0.0).toDouble();
    final receiptCount = _data?['receipt_count'] ?? 0;
    final reportCount = _data?['report_count'] ?? 0;

    return Row(
      children: [
        Expanded(
          child: Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.attach_money,
                       color: theme.colorScheme.onPrimaryContainer),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('AED ${totalSpent.toStringAsFixed(2)}',
                         style: theme.textTheme.titleLarge?.copyWith(
                           fontWeight: FontWeight.bold,
                           color: theme.colorScheme.onPrimaryContainer,
                         )),
                  ),
                  Text('Approved Spend',
                       style: theme.textTheme.bodySmall?.copyWith(
                         color: theme.colorScheme.onPrimaryContainer,
                       )),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.receipt_long),
                  const SizedBox(height: 8),
                  Text('$receiptCount',
                       style: theme.textTheme.titleLarge?.copyWith(
                         fontWeight: FontWeight.bold)),
                  Text('Receipts', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.assignment),
                  const SizedBox(height: 8),
                  Text('$reportCount',
                       style: theme.textTheme.titleLarge?.copyWith(
                         fontWeight: FontWeight.bold)),
                  Text('Reports', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBreakdown(ThemeData theme) {
    final statusMap =
        (_data?['status_breakdown'] as Map<String, dynamic>?) ?? {};
    if (statusMap.isEmpty) return const SizedBox.shrink();

    final statusColors = {
      'Pending': Colors.orange,
      'Approved': Colors.green,
      'Reimbursed': Colors.blue,
    };

    final total = statusMap.values.fold<int>(0, (s, v) => s + (v as int));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Receipt Status', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: statusMap.entries.map((e) {
                    final count = (e.value as int);
                    final fraction = total > 0 ? count / total : 0.0;
                    return Expanded(
                      flex: (fraction * 1000).toInt().clamp(1, 1000),
                      child: Container(
                        color: statusColors[e.key] ?? Colors.grey,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Labels
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: statusMap.entries.map((e) {
                final color = statusColors[e.key] ?? Colors.grey;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(
                          color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text('${e.value} ${e.key}',
                        style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500)),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChart(ThemeData theme) {
    final breakdown =
        (_data?['category_breakdown'] as Map<String, dynamic>?) ?? {};

    if (breakdown.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Text('No spending data yet',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.outline)),
          ),
        ),
      );
    }

    final sections = breakdown.entries.map((e) {
      final value = (e.value as num).toDouble();
      final color = Categories.colorFor(e.key);
      return PieChartSectionData(
        value: value,
        title: 'AED ${value.toStringAsFixed(0)}',
        color: color,
        radius: 80,
        titleStyle: const TextStyle(
          fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Spending by Category',
                 style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            SizedBox(
              height: 220,
              child: PieChart(PieChartData(
                sections: sections,
                centerSpaceRadius: 40,
                sectionsSpace: 2,
              )),
            ),
            const SizedBox(height: 12),
            // Legend
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: breakdown.keys.map((cat) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12, height: 12,
                      decoration: BoxDecoration(
                        color: Categories.colorFor(cat),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(cat, style: theme.textTheme.bodySmall),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyChart(ThemeData theme) {
    final monthly =
        (_data?['monthly_spending'] as Map<String, dynamic>?) ?? {};

    if (monthly.isEmpty) {
      return const SizedBox.shrink();
    }

    final sortedKeys = monthly.keys.toList()..sort();
    final barGroups = sortedKeys.asMap().entries.map((entry) {
      final value = (monthly[entry.value] as num).toDouble();
      return BarChartGroupData(
        x: entry.key,
        barRods: [
          BarChartRodData(
            toY: value,
            color: theme.colorScheme.primary,
            width: 24,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Monthly Spending',
                 style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(BarChartData(
                barGroups: barGroups,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, _) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= sortedKeys.length) {
                          return const SizedBox.shrink();
                        }
                        final key = sortedKeys[idx];
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(key.substring(5),
                              style: theme.textTheme.bodySmall),
                        );
                      },
                    ),
                  ),
                ),
              )),
            ),
          ],
        ),
      ),
    );
  }
}
