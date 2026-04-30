import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction_model.dart';
import '../widgets/premium_app_bar.dart';

class SelectionNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void clear() => state = <String>{};

  void selectAll(Iterable<String> ids) => state = ids.toSet();

  void toggle(String id) {
    if (state.contains(id)) {
      state = {...state}..remove(id);
    } else {
      state = {...state, id};
    }
  }

  void add(String id) {
    state = {...state, id};
  }
}

final selectionProvider = NotifierProvider<SelectionNotifier, Set<String>>(
  SelectionNotifier.new,
);

class FilterScreen extends ConsumerStatefulWidget {
  const FilterScreen({super.key});

  @override
  ConsumerState<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends ConsumerState<FilterScreen> {
  @override
  Widget build(BuildContext context) {
    final selectedIds = ref.watch(selectionProvider);
    final isSelectionMode = selectedIds.isNotEmpty;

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
      appBar: isSelectionMode
          ? AppBar(
              backgroundColor: const Color(0xFF00695C),
              iconTheme: const IconThemeData(color: Colors.white),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  ref.read(selectionProvider.notifier).clear();
                },
              ),
              title: Text(
                '${selectedIds.length} items selected',
                style: const TextStyle(color: Colors.white),
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    transactions.isNotEmpty &&
                            selectedIds.length >= transactions.length
                        ? Icons.remove_done_outlined
                        : Icons.done_all,
                  ),
                  tooltip:
                      transactions.isNotEmpty &&
                          selectedIds.length >= transactions.length
                      ? 'Deselect All'
                      : 'Select All',
                  onPressed: () {
                    if (transactions.isNotEmpty &&
                        selectedIds.length >= transactions.length) {
                      ref.read(selectionProvider.notifier).clear();
                    } else {
                      ref
                          .read(selectionProvider.notifier)
                          .selectAll(transactions.map((t) => t.id));
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Delete Selected',
                  onPressed: () =>
                      _deleteSelectedItems(transactions, selectedIds),
                ),
              ],
            )
          : PremiumAppBar(
                  title: 'Filter & Export',
                  actions: [
                    if (transactions.isNotEmpty)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_sweep,
                          color: Colors.white,
                        ),
                        tooltip: 'Delete All',
                        onPressed: () => _deleteAllWithExport(transactions),
                      ),
                    IconButton(
                      icon: const Icon(Icons.download, color: Colors.white),
                      tooltip: 'Download CSV',
                      onPressed: () =>
                          _exportAndShare(context, transactions, share: false),
                    ),
                    IconButton(
                      icon: const Icon(Icons.share, color: Colors.white),
                      tooltip: 'Share CSV',
                      onPressed: () =>
                          _exportAndShare(context, transactions, share: true),
                    ),
                  ],
                )
                as PreferredSizeWidget,
      body: Column(
        children: [
          // Filter Bar
          Container(
            color:
                Colors.transparent, // Background color is managed by Scaffold
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.filter_list,
                  color: Color(0xFF00695C),
                ), // Emerald Green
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
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Color(0xFF00695C),
                        ),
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
                              ref
                                  .read(dateFilterProvider.notifier)
                                  .updateState(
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
              onRefresh: () =>
                  ref.read(transactionsProvider.notifier).refreshTransactions(),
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
                      padding: const EdgeInsets.only(
                        bottom: 80,
                      ), // Padding for FAB
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        final tx = transactions[index];
                        final isSelected = selectedIds.contains(tx.id);
                        return Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFE0F2F1)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF00695C)
                                  : Colors.grey.shade200,
                              width: isSelected ? 2 : 1,
                            ),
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
                                if (!isSelectionMode) {
                                  ref
                                      .read(selectionProvider.notifier)
                                      .add(tx.id);
                                }
                              },
                              onTap: () {
                                if (isSelectionMode) {
                                  ref
                                      .read(selectionProvider.notifier)
                                      .toggle(tx.id);
                                } else {
                                  // Optional: Do something when tapped normally
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                                child: Row(
                                  children: [
                                    if (isSelectionMode)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 12,
                                        ),
                                        child: Icon(
                                          isSelected
                                              ? Icons.check_circle
                                              : Icons.radio_button_unchecked,
                                          color: isSelected
                                              ? const Color(0xFF00695C)
                                              : Colors.grey,
                                        ),
                                      ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: tx.paymentMode == PaymentMode.online
                                            ? const Color(0xFFE3F2FD)
                                            : const Color(0xFFFFF3E0),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        tx.paymentMode == PaymentMode.online ? 'Online' : 'Cash',
                                        style: TextStyle(
                                          color: tx.paymentMode == PaymentMode.online
                                              ? const Color(0xFF1976D2)
                                              : const Color(0xFFF57C00),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            DateFormat(
                                              'dd MMM yyyy, hh:mm a',
                                            ).format(tx.date),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: Color(0xFF263238),
                                            ),
                                          ),
                                          if (tx.sourceOrReason != null && tx.sourceOrReason!.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              tx.sourceOrReason!,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey[800],
                                                fontStyle: FontStyle.italic,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '+${currencyFormatter.format(tx.amount)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Color(
                                          0xFF00695C,
                                        ), // Emerald Green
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

  Future<void> _deleteSelectedItems(
    List<TransactionModel> allTransactions,
    Set<String> selectedIds,
  ) async {
    final count = selectedIds.length;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[50],
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_outline, color: Colors.red),
            ),
            const SizedBox(width: 12),
            const Text('Delete Selected?'),
          ],
        ),
        content: Text(
          'Are you sure you want to delete $count items? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: Colors.grey[700]),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final notifier = ref.read(transactionsProvider.notifier);
      await notifier.deleteTransactions(selectedIds);
      if (!mounted) return;
      ref.read(selectionProvider.notifier).clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Deleted $count items.')));
    }
  }

  Future<void> _deleteAllWithExport(List<TransactionModel> transactions) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[50],
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_sweep, color: Colors.red),
            ),
            const SizedBox(width: 12),
            const Text('Delete All Data?'),
          ],
        ),
        content: const Text(
          'This will permanently delete all filtered data. A backup report will be downloaded before deletion. Proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: Colors.grey[700]),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DELETE ALL'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    // Trigger auto-export
    StringBuffer csvBuffer = StringBuffer();
    csvBuffer.writeln("Date,Time,Payment Mode,Amount (INR),Source/Reason");
    for (var tx in transactions) {
      final dateStr = DateFormat('dd-MM-yyyy').format(tx.date);
      final timeStr = DateFormat('hh:mm a').format(tx.date);
      final modeStr = tx.paymentMode.name.toUpperCase();
      final reasonStr = (tx.sourceOrReason ?? '').replaceAll(',', ' ');
      csvBuffer.writeln("$dateStr,$timeStr,$modeStr,${tx.amount},$reasonStr");
    }
    String csvData = csvBuffer.toString();
    final dateSuffix = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'PraveenEsevai_Income_Backup_$dateSuffix.csv';

    String? savedPath = await FilePicker.saveFile(
      dialogTitle: 'Save Backup Before Deleting',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['csv'],
      bytes: Uint8List.fromList(utf8.encode(csvData)),
    );

    if (savedPath == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Deletion cancelled. Backup was not saved.'),
          ),
        );
      }
      return;
    }

    // Perform bulk delete
    final notifier = ref.read(transactionsProvider.notifier);
    await notifier.deleteTransactions(transactions.map((t) => t.id).toList());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('All data deleted. Backup saved to: $savedPath')),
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No data to export.')));
      return;
    }

    try {
      StringBuffer csvBuffer = StringBuffer();
      csvBuffer.writeln("Date,Time,Payment Mode,Amount (INR),Source/Reason");
      for (var tx in transactions) {
        final dateStr = DateFormat('dd-MM-yyyy').format(tx.date);
        final timeStr = DateFormat('hh:mm a').format(tx.date);
        final modeStr = tx.paymentMode.name.toUpperCase();
        final reasonStr = (tx.sourceOrReason ?? '').replaceAll(',', ' ');
        csvBuffer.writeln("$dateStr,$timeStr,$modeStr,${tx.amount},$reasonStr");
      }

      String csvData = csvBuffer.toString();
      final dateSuffix = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'PraveenEsevai_Income_$dateSuffix.csv';

      if (share) {
        final directory = await getTemporaryDirectory();
        final path = '${directory.path}/$fileName';
        final file = File(path);
        await file.writeAsString(csvData);
        // ignore: deprecated_member_use
        await Share.shareXFiles([
          XFile(path),
        ], text: 'Here is my Income Report.');
      } else {
        String? savedPath = await FilePicker.saveFile(
          dialogTitle: 'Save Income Report',
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: ['csv'],
          bytes: Uint8List.fromList(utf8.encode(csvData)),
        );

        if (!context.mounted) return;
        if (savedPath != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('File saved to: $savedPath')));
        }
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error exporting data: $e')));
    }
  }
}
