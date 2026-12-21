import 'package:material_ui/material_ui.dart';

/// One collection operation: a label, an icon, and the action to run.
///
/// The controller builds the same step list for the automatic workflow and for
/// the manual buttons, so both always process the same folders in the same way.
class ProcessStep {
  const ProcessStep({
    required this.label,
    required this.icon,
    required this.action,
  });

  final String label;
  final IconData icon;
  final Future<String> Function() action;
}
