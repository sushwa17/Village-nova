class OfflineMutationItem {
  final String clientMutationId;
  final String mutationType;
  final String displayTitle;
  final Map<String, dynamic> payload;
  final String createdAtIso;
  final String status; // queued | applied | duplicate_skipped | failed

  const OfflineMutationItem({
    required this.clientMutationId,
    required this.mutationType,
    required this.displayTitle,
    required this.payload,
    required this.createdAtIso,
    this.status = 'queued',
  });

  Map<String, dynamic> toStorageJson() {
    return {
      'client_mutation_id': clientMutationId,
      'mutation_type': mutationType,
      'display_title': displayTitle,
      'payload': payload,
      'created_at_iso': createdAtIso,
      'status': status,
    };
  }

  Map<String, dynamic> toBatchApiJson() {
    return {
      'client_mutation_id': clientMutationId,
      'mutation_type': mutationType,
      'client_timestamp': createdAtIso,
      'payload': payload,
    };
  }

  factory OfflineMutationItem.fromJson(Map<String, dynamic> json) {
    return OfflineMutationItem(
      clientMutationId: json['client_mutation_id'] as String? ?? '',
      mutationType: json['mutation_type'] as String? ?? 'farm_activity',
      displayTitle: json['display_title'] as String? ?? 'Offline Record',
      payload: Map<String, dynamic>.from(json['payload'] as Map? ?? {}),
      createdAtIso: json['created_at_iso'] as String? ?? '',
      status: json['status'] as String? ?? 'queued',
    );
  }
}

class SyncBatchSummaryModel {
  final String batchId;
  final int processedCount;
  final int appliedCount;
  final int duplicateCount;
  final int failedCount;
  final String syncedAtIso;

  const SyncBatchSummaryModel({
    required this.batchId,
    required this.processedCount,
    required this.appliedCount,
    required this.duplicateCount,
    required this.failedCount,
    required this.syncedAtIso,
  });

  factory SyncBatchSummaryModel.fromJson(Map<String, dynamic> json) {
    return SyncBatchSummaryModel(
      batchId: json['batch_id'] as String? ?? '',
      processedCount: (json['processed_count'] as num?)?.toInt() ?? 0,
      appliedCount: (json['applied_count'] as num?)?.toInt() ?? 0,
      duplicateCount: (json['duplicate_count'] as num?)?.toInt() ?? 0,
      failedCount: (json['failed_count'] as num?)?.toInt() ?? 0,
      syncedAtIso: json['synced_at'] as String? ?? '',
    );
  }
}
