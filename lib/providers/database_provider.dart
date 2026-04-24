import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction_model.dart';

final databaseProvider = Provider<DatabaseService>((ref) => DatabaseService());

class DatabaseService {
  static const String _transactionsBoxName = 'transactions';

  Box<TransactionModel>? _transactionsBox;

  Box<TransactionModel> get transactionsBox => _transactionsBox!;

  Future<void> initDatabase() async {
    await Hive.initFlutter();
    
    // Register Adapters
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(PaymentModeAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(TransactionModelAdapter());
    }

    // Open Box
    _transactionsBox = await Hive.openBox<TransactionModel>(_transactionsBoxName);
  }
}
