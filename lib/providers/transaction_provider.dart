import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction_model.dart';
import 'database_provider.dart';

enum DateFilterType { today, yesterday, custom, all }

class DateFilterState {
  final DateFilterType type;
  final DateTime? startDate;
  final DateTime? endDate;

  DateFilterState({required this.type, this.startDate, this.endDate});
}

class DateFilterNotifier extends Notifier<DateFilterState> {
  @override
  DateFilterState build() {
    return DateFilterState(type: DateFilterType.all);
  }

  void updateState(DateFilterState newState) {
    state = newState;
  }
}

final dateFilterProvider = NotifierProvider<DateFilterNotifier, DateFilterState>(() {
  return DateFilterNotifier();
});

final transactionsProvider = NotifierProvider<TransactionsNotifier, List<TransactionModel>>(() {
  return TransactionsNotifier();
});

class TransactionsNotifier extends Notifier<List<TransactionModel>> {
  @override
  List<TransactionModel> build() {
    return _getTransactions();
  }

  List<TransactionModel> _getTransactions() {
    final dbService = ref.read(databaseProvider);
    final transactions = dbService.transactionsBox.values.toList();
    transactions.sort((a, b) => b.date.compareTo(a.date));
    return transactions;
  }

  void _loadTransactions() {
    state = _getTransactions();
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    final dbService = ref.read(databaseProvider);
    await dbService.transactionsBox.put(transaction.id, transaction);
    _loadTransactions();
  }

  Future<void> addTransactions(List<TransactionModel> transactions) async {
    final dbService = ref.read(databaseProvider);
    final Map<String, TransactionModel> entries = {
      for (var tx in transactions) tx.id: tx
    };
    await dbService.transactionsBox.putAll(entries);
    _loadTransactions();
  }

  Future<void> deleteTransaction(String id) async {
    final dbService = ref.read(databaseProvider);
    await dbService.transactionsBox.delete(id);
    _loadTransactions();
  }

  Future<void> deleteTransactions(Iterable<String> ids) async {
    final dbService = ref.read(databaseProvider);
    await dbService.transactionsBox.deleteAll(ids);
    _loadTransactions();
  }

  Future<void> refreshTransactions() async {
    // Adding a tiny delay so the refresh indicator shows up briefly and gives UI feedback
    await Future.delayed(const Duration(milliseconds: 400));
    _loadTransactions();
  }
}

// Provider that automatically filters transactions based on the active date filter
final filteredTransactionsProvider = Provider<List<TransactionModel>>((ref) {
  final allTransactions = ref.watch(transactionsProvider);
  final filter = ref.watch(dateFilterProvider);

  if (filter.type == DateFilterType.all) {
    return allTransactions;
  }

  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final yesterdayStart = todayStart.subtract(const Duration(days: 1));

  return allTransactions.where((tx) {
    if (filter.type == DateFilterType.today) {
      return tx.date.isAfter(todayStart) || tx.date.isAtSameMomentAs(todayStart);
    } else if (filter.type == DateFilterType.yesterday) {
      return (tx.date.isAfter(yesterdayStart) || tx.date.isAtSameMomentAs(yesterdayStart)) &&
          tx.date.isBefore(todayStart);
    } else if (filter.type == DateFilterType.custom && filter.startDate != null && filter.endDate != null) {
      // endDate should be inclusive to the end of the day
      final endInclusive = DateTime(filter.endDate!.year, filter.endDate!.month, filter.endDate!.day, 23, 59, 59);
      return (tx.date.isAfter(filter.startDate!) || tx.date.isAtSameMomentAs(filter.startDate!)) &&
          (tx.date.isBefore(endInclusive) || tx.date.isAtSameMomentAs(endInclusive));
    }
    return true;
  }).toList();
});

// Calculate total balance based on CURRENTLY FILTERED transactions
final totalBalanceProvider = Provider<double>((ref) {
  final transactions = ref.watch(filteredTransactionsProvider);
  return transactions.fold(0.0, (sum, item) => sum + item.amount);
});

// Provider for strictly today's transactions (used in HomeScreen)
final todayTransactionsProvider = Provider<List<TransactionModel>>((ref) {
  final allTransactions = ref.watch(transactionsProvider);
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  
  return allTransactions.where((tx) {
    return tx.date.isAfter(todayStart) || tx.date.isAtSameMomentAs(todayStart);
  }).toList();
});

// Provider for today's total balance
final todayBalanceProvider = Provider<double>((ref) {
  final transactions = ref.watch(todayTransactionsProvider);
  return transactions.fold(0.0, (sum, item) => sum + item.amount);
});
