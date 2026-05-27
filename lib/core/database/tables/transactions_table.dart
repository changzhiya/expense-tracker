import 'package:drift/drift.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get time => dateTime()();
  RealColumn get amount => real()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  TextColumn get type => text()(); // 'income' | 'expense'
  TextColumn get source =>
      text().withDefault(const Constant('manual'))(); // 'manual' | 'import_wechat' | 'import_alipay' | 'ai_chat'
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
