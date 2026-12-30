bool hasCompleteTomorrowWarehouseStock(
  Map<String, int> requested,
  Map<String, int> warehouse,
) {
  if (requested.isEmpty || warehouse.isEmpty) return false;

  for (final entry in requested.entries) {
    if (entry.key.trim().isEmpty || entry.value <= 0) return false;

    final available = warehouse[entry.key];
    if (available == null || available < 0) return false;
  }

  return true;
}
