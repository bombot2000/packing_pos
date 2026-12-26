import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packing_pos/data/database/packing_database.dart';
import 'package:packing_pos/data/repositories/packing_transaction_repository.dart';
import 'package:packing_pos/features/packing/packing_receipt_detail_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('nota refund penuh dapat dibatalkan tetapi tidak diedit',
      (tester) async {
    sqfliteFfiInit();
    final db =
        await databaseFactoryFfiNoIsolate.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    final database = await PackingDatabase.createForTesting(db);
    final repo = PackingTransactionRepository(database: database);
    await repo.save(const PackingTransactionDraft(
      lengthCm: 1,
      widthCm: 1,
      heightCm: 1,
      calculationSnapshot: {},
      sellingPrice: 50000,
    ));
    final id = (await repo.listReceipts()).single['id'] as int;
    await repo.addReceiptPayment(
        receiptId: id, amount: 50000, paymentMethod: 'cash');
    final payment = (await repo.receiptPaymentsFor(id)).single;
    await repo.addReceiptRefund(
      receiptId: id,
      receiptPaymentId: payment['id'] as int,
      amount: 50000,
      refundMethod: 'cash',
      reason: 'Batal',
    );
    await tester.pumpWidget(MaterialApp(
        home: PackingReceiptDetailScreen(
      receiptId: id,
      database: database,
    )));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit nota'), findsNothing);
    await tester.tap(find.byTooltip('Batalkan nota'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        'Refund penuh');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Batalkan nota'));
    await tester.pumpAndSettle();
    expect((await repo.findReceiptById(id))!['status'], 'cancelled');
    expect(await repo.listReceivables(), isEmpty);
  });
}
