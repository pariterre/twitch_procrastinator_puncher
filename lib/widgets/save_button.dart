import 'package:material_ui/material_ui.dart';
import 'package:twitch_procastinator_puncher/models/app_theme.dart';
import 'package:twitch_procastinator_puncher/providers/app_preferences.dart';

class SaveButton extends StatefulWidget {
  const SaveButton({super.key});

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  @override
  void initState() {
    super.initState();
    AppPreferences.of(context, listen: false)
        .cloud
        .onConnectionStatusChanged
        .listen(_refresh);
  }

  @override
  void dispose() {
    AppPreferences.of(context, listen: false)
        .cloud
        .onConnectionStatusChanged
        .cancel(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final padding = ThemePadding.normal(context);
    final preferences = AppPreferences.of(context);

    return preferences.isReadyToSave
        ? Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: InkWell(
              onTap:
                  preferences.isReadyToSave ? () => preferences.save() : null,
              child: Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                      preferences.cloud.isConnected
                          ? Icons.cloud_upload
                          : Icons.save_as_sharp,
                      color: Colors.white)),
            ),
          )
        : SizedBox.shrink();
  }
}
