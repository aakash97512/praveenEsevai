import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/transaction_provider.dart';
import '../models/transaction_model.dart';
import '../widgets/animated_delete_dialog.dart';
import '../widgets/premium_app_bar.dart';

class FilterScreen extends ConsumerWidget {
  const FilterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(filteredTransactionsProvider);
    final filterState = ref.watch(dateFilterProvider);
    final totalBalance = ref.watch(totalBalanceProvider);

    final currencyFormatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: Colors.grey[50], // Soft background
      appBar: PremiumAppBar(
        title: 'Filter & Export',
        actions: [
          IconButton(
            icon: const Icon(Icons.download, color: Colors.white),
            tooltip: 'Download CSV',
            onPressed: () => _exportAndShare(context, transactions, share: false),
          ),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            tooltip: 'Share CSV',
            onPressed: () => _exportAndShare(context, transactions, share: true),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Bar
          Container(
            color: Colors.transparent, // Background color is managed by Scaffold
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.filter_list, color: Color(0xFF00695C)), // Emerald Green
                const SizedBox(width: 8),
                const Text(
                  'Date Range:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF263238),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<DateFilterType>(
                        value: filterState.type,
                        isExpanded: true,
                        icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF00695C)),
                        items: const [
                          DropdownMenuItem(
                            value: DateFilterType.all,
                            child: Text('All Time'),
                          ),
                          DropdownMenuItem(
                            value: DateFilterType.today,
                            child: Text('Today'),
                          ),
                          DropdownMenuItem(
                            value: DateFilterType.yesterday,
                            child: Text('Yesterday'),
                          ),
                          DropdownMenuItem(
                            value: DateFilterType.custom,
                            child: Text('Custom Date Range'),
                          ),
                        ],
                        onChanged: (type) async {
                          if (type == null) return;

                          if (type == DateFilterType.custom) {
                            final picked = await showDateRangePicker(
                              context: context,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2101),
                              builder: (context, child) {
                                return Theme(
                                  data: Theme.of(context).copyWith(
                                    colorScheme: const ColorScheme.light(
                                      primary: Color(0xFF00695C),
                                    ),
                                  ),
                                  child: child!,
                                );
                              },
                            );
                            if (picked != null) {
                              ref.read(dateFilterProvider.notifier).updateState(
                                    DateFilterState(
                                      type: type,
                                      startDate: picked.start,
                                      endDate: picked.end,
                                    ),
                                  );
                            }
                          } else {
                            ref
                                .read(dateFilterProvider.notifier)
                                .updateState(DateFilterState(type: type));
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Total Filtered Balance Card
          if (transactions.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Filtered',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getFilterLabel(filterState),
                        style: const TextStyle(
                          color: Color(0xFF00695C),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    currencyFormatter.format(totalBalance),
                    style: const TextStyle(
                      color: Color(0xFF00695C),
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),

          // Transactions List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(transactionsProvider.notifier).refreshTransactions(),
              color: const Color(0xFF00695C),
              child: transactions.isEmpty
                  ? CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 64,
                                  color: Colors.grey[300],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No transactions found for this filter.',
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 80), // Padding for FAB
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        final tx = transactions[index];
                      return Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onLongPress: () {
                              showAnimatedDeleteDialog(context, ref, tx);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: tx.paymentMode == PaymentMode.online
                                          ? const Color(0xFFE3F2FD) // Light blue
                                          : const Color(0xFFFFF3E0), // Light orange
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      tx.paymentMode == PaymentMode.online
                                          ? Icons.account_balance
                                          : Icons.money,
                                      color: tx.paymentMode == PaymentMode.online
                                          ? const Color(0xFF1976D2)
                                          : const Color(0xFFF57C00),
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          DateFormat('dd MMM yyyy, hh:mm a').format(tx.date),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Color(0xFF263238),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          tx.paymentMode.name.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                            fontWeight: FontWeight.w500,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '+${currencyFormatter.format(tx.amount)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Color(0xFF00695C), // Emerald Green
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }

  String _getFilterLabel(DateFilterState filter) {
    switch (filter.type) {
      case DateFilterType.all:
        return 'All Time';
      case DateFilterType.today:
        return 'Today';
      case DateFilterType.yesterday:
        return 'Yesterday';
      case DateFilterType.custom:
        if (filter.startDate != null && filter.endDate != null) {
          return '${DateFormat('dd MMM').format(filter.startDate!)} - ${DateFormat('dd MMM').format(filter.endDate!)}';
        }
        return 'Custom';
    }
  }

  Future<void> _exportAndShare(
    BuildContext context,
    List<TransactionModel> transactions, {
    required bool share,
  }) async {
    if (transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No data to export.')),
      );
      return;
    }

    try {
      // 1. Create CSV Data Manually
      StringBuffer csvBuffer = StringBuffer();
      // Header
      csvBuffer.writeln("Date,Time,Payment Mode,Amount (INR)");

      // Rows
      for (var tx in transactions) {
        final dateStr = DateFormat('dd-MM-yyyy').format(tx.date);
        final timeStr = DateFormat('hh:mm a').format(tx.date);
        final modeStr = tx.paymentMode.name.toUpperCase();
        csvBuffer.writeln("$dateStr,$timeStr,$modeStr,${tx.amount}");
      }

      String csvData = csvBuffer.toString();

      // 2. Save to file
      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/income_report_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(path);
      await file.writeAsString(csvData);

      if (share) {
        // 3. Share File
        // ignore: deprecated_member_use
        await Share.shareXFiles([XFile(path)], text: 'Here is my Income Report.');
      } else {
        if (!context.mounted) return;
        // Just Download/Save locally message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File saved to: $path')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error exporting data: $e')),
      );
    }
  }
}
