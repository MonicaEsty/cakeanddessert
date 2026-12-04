import 'dart:convert';

import 'local_database_service.dart';

class PendingOperationService {
  final LocalDatabaseService _databaseService =
      LocalDatabaseService.instance;

  Future<void> addCreateOperation({
    required int localProductId,
    required Map<String, dynamic> payload,
  }) async {
    final db = await _databaseService.database;

    await db.insert(
      'pending_operations',
      {
        'operation': 'create',
        'local_product_id': localProductId,
        'payload': jsonEncode(payload),
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  Future<void> addDeleteOperation({
    required int productId,
  }) async {
    final db = await _databaseService.database;

    await db.insert(
      'pending_operations',
      {
        'operation': 'delete',
        'local_product_id': productId,
        'payload': null,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  Future<List<Map<String, dynamic>>> getPendingOperations() async {
    final db = await _databaseService.database;

    return db.query(
      'pending_operations',
      orderBy: 'id ASC',
    );
  }

  Future<void> deleteOperation(
    int operationId,
  ) async {
    final db = await _databaseService.database;

    await db.delete(
      'pending_operations',
      where: 'id = ?',
      whereArgs: [operationId],
    );
  }

  Future<int> countPendingOperations() async {
    final db = await _databaseService.database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM pending_operations',
    );

    return (result.first['total'] as int?) ?? 0;
  }
}