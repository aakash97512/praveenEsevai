import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

enum PaymentMode { cash, online }

class PaymentModeAdapter extends TypeAdapter<PaymentMode> {
  @override
  final int typeId = 3;

  @override
  PaymentMode read(BinaryReader reader) {
    return PaymentMode.values[reader.readInt()];
  }

  @override
  void write(BinaryWriter writer, PaymentMode obj) {
    writer.writeInt(obj.index);
  }
}

class TransactionModel {
  final String id;
  final double amount;
  final DateTime date;
  final PaymentMode paymentMode;
  final String? sourceOrReason;

  TransactionModel({
    String? id,
    required this.amount,
    required this.date,
    required this.paymentMode,
    this.sourceOrReason,
  }) : id = id ?? const Uuid().v4();
}

class TransactionModelAdapter extends TypeAdapter<TransactionModel> {
  @override
  final int typeId = 4;

  @override
  TransactionModel read(BinaryReader reader) {
    final id = reader.readString();
    final amount = reader.readDouble();
    final date = DateTime.fromMillisecondsSinceEpoch(reader.readInt());
    final paymentMode = reader.read() as PaymentMode;
    
    String? sourceOrReason;
    try {
      if (reader.availableBytes > 0) {
        final hasSource = reader.readBool();
        if (hasSource) {
          sourceOrReason = reader.readString();
        }
      }
    } catch (e) {
      // old format without sourceOrReason
    }

    return TransactionModel(
      id: id,
      amount: amount,
      date: date,
      paymentMode: paymentMode,
      sourceOrReason: sourceOrReason,
    );
  }

  @override
  void write(BinaryWriter writer, TransactionModel obj) {
    writer.writeString(obj.id);
    writer.writeDouble(obj.amount);
    writer.writeInt(obj.date.millisecondsSinceEpoch);
    writer.write(obj.paymentMode);
    
    final hasSource = obj.sourceOrReason != null && obj.sourceOrReason!.isNotEmpty;
    writer.writeBool(hasSource);
    if (hasSource) {
      writer.writeString(obj.sourceOrReason!);
    }
  }
}
