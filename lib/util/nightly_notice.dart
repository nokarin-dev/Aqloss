import 'package:aqloss/app_channel.dart';
import 'package:aqloss/l10n/l10n.dart';
import 'package:aqloss/util/notices.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> maybeShowNightlyNotice(
  BuildContext context, {
  bool isNightly = kIsNightly,
}) async {
  if (!isNightly) return;
  final prefs = await SharedPreferences.getInstance();
  if (!shouldShowNightlyNotice(
    isNightly: isNightly,
    acked: prefs.getBool(kNightlyAckPref) == true,
  )) {
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(tr(kNightlyBuildTitle)),
        content: Text(tr(kNightlyBuildMessage)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr('updates.ok')),
          ),
        ],
      );
    },
  );
  await prefs.setBool(kNightlyAckPref, true);
}
