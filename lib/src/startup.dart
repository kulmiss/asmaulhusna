/// Runs the work after the first frame, one step after another.
///
/// Each step is on its own: if one fails (for example Play or Firebase is not
/// reachable), the error goes to [onError] and the next steps still run.
Future<void> runStartupSteps(
  List<(String, Future<void> Function())> steps, {
  required void Function(String step, Object error, StackTrace stack) onError,
}) async {
  for (final (name, step) in steps) {
    try {
      await step();
    } catch (e, stack) {
      onError(name, e, stack);
    }
  }
}
