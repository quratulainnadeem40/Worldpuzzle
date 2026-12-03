class QaCheckEntry {
  final String stepId;
  final String title;
  final bool passed;
  final String? note;

  const QaCheckEntry({
    required this.stepId,
    required this.title,
    required this.passed,
    this.note,
  });
}

abstract final class QaExecutionLog {
  static bool allPassed(List<QaCheckEntry> entries) {
    if (entries.isEmpty) return false;
    return entries.every((entry) => entry.passed);
  }

  static List<QaCheckEntry> failedEntries(List<QaCheckEntry> entries) {
    return entries.where((entry) => !entry.passed).toList(growable: false);
  }

  static String summarize(List<QaCheckEntry> entries) {
    final total = entries.length;
    final passedCount = entries.where((e) => e.passed).length;
    final failed = failedEntries(entries);
    final buffer = StringBuffer()
      ..writeln('Offline QA Summary: $passedCount/$total passed');

    for (final item in entries) {
      final status = item.passed ? 'PASS' : 'FAIL';
      final noteSuffix =
          (item.note != null && item.note!.trim().isNotEmpty)
              ? ' — ${item.note!.trim()}'
              : '';
      buffer.writeln('[$status] ${item.stepId}: ${item.title}$noteSuffix');
    }

    if (failed.isEmpty) {
      buffer.writeln('Status: Ready for release sign-off.');
    } else {
      buffer.writeln('Action required: Fix ${failed.length} failed check(s).');
    }

    return buffer.toString().trimRight();
  }
}