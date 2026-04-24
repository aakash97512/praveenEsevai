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

  TransactionModel({
    String? id,
    required this.amount,
    required this.date,
    required this.paymentMode,
  }) : id = id ?? const Uuid().v4();
}

class TransactionModelAdapter extends TypeAdapter<TransactionModel> {
  @override
  final int typeId = 4;

  @override
  TransactionModel read(BinaryReader reader) {
    return TransactionModel(
      id: reader.readString(),
      amount: reader.readDouble(),
      date: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      paymentMode: reader.read() as PaymentMode,
    );
  }

  @override
  void write(BinaryWriter writer, TransactionModel obj) {
    writer.writeString(obj.id);
    writer.writeDouble(obj.amount);
    writer.writeInt(obj.date.millisecondsSinceEpoch);
    writer.write(obj.paymentMode);
  }
}
