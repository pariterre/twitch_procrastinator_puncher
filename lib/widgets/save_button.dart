import 'package:material_ui/material_ui.dart';
import 'package:twitch_procastinator_puncher/models/app_theme.dart';
import 'package:twitch_procastinator_puncher/providers/app_preferences.dart';

class SaveButton extends StatelessWidget {
  const SaveButton({super.key});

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
                  child: Icon(Icons.save_as_sharp, color: Colors.white)),
            ),
          )
        : SizedBox.shrink();
  }
}
