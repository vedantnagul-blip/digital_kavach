import 'package:workmanager/workmanager.dart';

/// Temporary compatibility dispatcher.
///
/// This does not run any AI model, scan messages, or make network requests.
/// Existing tasks delivered to this dispatcher are marked complete.
@pragma('vm:entry-point')
void aiScanWorkerDispatcher() {
  Workmanager().executeTask(
        (String task, Map<String, dynamic>? inputData) async {
      return true;
    },
  );
}