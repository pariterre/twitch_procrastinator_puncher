import 'package:material_ui/material_ui.dart';
import 'package:twitch_procastinator_puncher/providers/app_preferences.dart';
import 'package:twitch_procastinator_puncher/providers/cloud_manager.dart';
import 'package:twitch_procastinator_puncher/providers/participants.dart';

class ConnectToCloudDialog extends StatefulWidget {
  const ConnectToCloudDialog({super.key});

  @override
  State<ConnectToCloudDialog> createState() => _ConnectToCloudDialogState();
}

class _ConnectToCloudDialogState extends State<ConnectToCloudDialog> {
  late final _emailController = TextEditingController()
    ..addListener(_validateEmail);
  late final _passwordController = TextEditingController()
    ..addListener(_validatePassword);
  late final _repeatPasswordController = TextEditingController()
    ..addListener(_validateRepeatPassword);
  bool _emailIsValid = false;
  bool _passwordIsValid = false;
  bool _repeatPasswordIsValid = false;
  bool _shouldObscurePassword = true;
  bool _shouldObscureRepeatPassword = true;
  bool _isNewUser = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _repeatPasswordController.dispose();

    super.dispose();
  }

  void _validateEmail() {
    final regexp = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
    setState(() {
      _emailIsValid = regexp.hasMatch(_emailController.text);
    });
  }

  void _validatePassword() {
    final regexp = RegExp(
        r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$');
    setState(() {
      _passwordIsValid = regexp.hasMatch(_passwordController.text);
      _repeatPasswordIsValid = false;
    });
  }

  void _validateRepeatPassword() {
    setState(() => _repeatPasswordIsValid =
        _passwordController.text == _repeatPasswordController.text);
  }

  void _connect() async {
    final preferences = AppPreferences.of(context, listen: false);
    final participants = Participants.of(context, listen: false);

    final User? user = _isNewUser
        ? await preferences.cloud.createUser(
            email: _emailController.text, password: _passwordController.text)
        : await preferences.cloud.signIn(
            email: _emailController.text, password: _passwordController.text);

    final fetchedData = await Future.wait([
      preferences.cloud.fetchPreferences(),
      preferences.cloud.fetchParticipants()
    ]);
    if (!mounted) return;

    final fetchedPreferences = fetchedData[0] as AppPreferences?;
    if (fetchedPreferences != null &&
        fetchedPreferences.savedAt != preferences.savedAt) {
      final result = await showDialog<_LocalOrCloudOptions>(
          context: context,
          barrierDismissible: false,
          builder: (context) => _LocalOrCloudDialog(
              title: preferences.texts.controllerConnectCloudPreferencesTitle,
              localDate: preferences.savedAt,
              cloudDate: fetchedPreferences.savedAt));

      // Wait for 2 frames before setting it back to false (the UI should be updated then)
      WidgetsBinding.instance.scheduleFrameCallback((_) {
        WidgetsBinding.instance.scheduleFrameCallback((_) {
          preferences.forceUpdateFields = false;
        });
      });

      if (result == _LocalOrCloudOptions.cloud) {
        preferences.copyFrom(fetchedPreferences);
      }
      preferences.save(forceSave: true);
      preferences.forceUpdateFields = true;
    }

    if (!mounted) return;
    final fetchedParticipants = fetchedData[1] as Participants?;
    if (fetchedParticipants != null &&
        fetchedParticipants.savedAt != participants.savedAt) {
      final result = await showDialog<_LocalOrCloudOptions>(
          context: context,
          barrierDismissible: false,
          builder: (context) => _LocalOrCloudDialog(
              title: preferences.texts.controllerConnectCloudParticipantsTitle,
              localDate: participants.savedAt,
              cloudDate: fetchedParticipants.savedAt));
      if (result == _LocalOrCloudOptions.cloud) {
        participants.copyFrom(fetchedParticipants,
            mustFollowForFaming: preferences.mustFollowForFaming.value,
            whitelist: preferences.textWhitelist.text,
            blacklist: preferences.textBlacklist.text);
      }
      participants.save();
    }

    if (!mounted) return;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(preferences.texts.controllerConnectCloudFailed)));
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferences.of(context);

    return AlertDialog(
      title: Text(preferences.texts.controllerConnectCloudTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 400,
            child: TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                    label:
                        Text(preferences.texts.controllerConnectCloudEmail))),
          ),
          SizedBox(
            width: 400,
            child: TextFormField(
                controller: _passwordController,
                obscureText: _shouldObscurePassword,
                decoration: InputDecoration(
                    suffixIcon: IconButton(
                      icon: Icon(_shouldObscurePassword
                          ? Icons.remove_red_eye_outlined
                          : Icons.remove_red_eye),
                      onPressed: () {
                        setState(() =>
                            _shouldObscurePassword = !_shouldObscurePassword);
                      },
                    ),
                    label: Text(
                        preferences.texts.controllerConnectCloudPassword))),
          ),
          if (_isNewUser)
            SizedBox(
              width: 400,
              child: TextFormField(
                  controller: _repeatPasswordController,
                  obscureText: _shouldObscureRepeatPassword,
                  decoration: InputDecoration(
                      suffixIcon: IconButton(
                        icon: Icon(_shouldObscureRepeatPassword
                            ? Icons.remove_red_eye_outlined
                            : Icons.remove_red_eye),
                        onPressed: () {
                          setState(() => _shouldObscureRepeatPassword =
                              !_shouldObscureRepeatPassword);
                        },
                      ),
                      label: Text(
                          preferences.texts.controllerConnectCloudPassword))),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Align(
              alignment: AlignmentGeometry.centerRight,
              child: TextButton(
                  onPressed: () {
                    setState(() => _isNewUser = !_isNewUser);
                  },
                  child: Text(_isNewUser
                      ? preferences.texts.controllerConnectCloudIsNew
                      : preferences.texts.controllerConnectCloudIsNotNew)),
            ),
          )
        ],
      ),
      actions: [
        OutlinedButton(
          child: Text(preferences.texts.miscCancel,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.secondary)),
          onPressed: () => Navigator.pop(context, false),
        ),
        ElevatedButton(
          onPressed: (_emailIsValid &&
                  _passwordIsValid &&
                  (!_isNewUser || _repeatPasswordIsValid))
              ? _connect
              : null,
          child: Text(preferences.texts.miscConfirm,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

enum _LocalOrCloudOptions { local, cloud }

class _LocalOrCloudDialog extends StatefulWidget {
  const _LocalOrCloudDialog(
      {required this.title, required this.localDate, required this.cloudDate});

  final String title;
  final DateTime? localDate;
  final DateTime? cloudDate;

  @override
  State<_LocalOrCloudDialog> createState() => _LocalOrCloudDialogState();
}

class _LocalOrCloudDialogState extends State<_LocalOrCloudDialog> {
  late _LocalOrCloudOptions _currentValue = _LocalOrCloudOptions.local;

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferences.of(context, listen: false);

    return AlertDialog(
      title: Text(widget.title),
      content: RadioGroup(
          onChanged: (value) => setState(() => _currentValue = value!),
          groupValue: _currentValue,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile(
                value: _LocalOrCloudOptions.local,
                title: Text(
                    '${preferences.texts.controllerConnectCloudPreferencesLocal} (${widget.localDate ?? preferences.texts.controllerConnectCloudPreferencesUnkwnownDate})'),
              ),
              RadioListTile(
                value: _LocalOrCloudOptions.cloud,
                title: Text(
                    '${preferences.texts.controllerConnectCloudPreferencesCloud} (${widget.cloudDate ?? preferences.texts.controllerConnectCloudPreferencesUnkwnownDate})'),
              )
            ],
          )),
      actions: [
        ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(_currentValue);
            },
            child: Text(preferences.texts.miscConfirm))
      ],
    );
  }
}
