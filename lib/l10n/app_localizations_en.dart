// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get language => 'Language';

  @override
  String get system => 'System default';

  @override
  String get settings => 'Settings';

  @override
  String get refresh => 'Refresh';

  @override
  String get exit => 'Exit';

  @override
  String get loadError => 'Could not load config.json.';

  @override
  String get discard => 'Discard local changes?';

  @override
  String get cancel => 'Cancel';

  @override
  String get reload => 'Reload';

  @override
  String get saveFailed => 'Could not save.';

  @override
  String get saveError => 'Could not save config.json.';

  @override
  String get conflict => 'Conflicting edits in config.json.';

  @override
  String get distanceError => 'Close distance must exceed the dead zone.';

  @override
  String get ring => 'Ring';

  @override
  String get actions => 'Actions';

  @override
  String get rightClick => 'Right-click';

  @override
  String get apply => 'Apply';

  @override
  String get save => 'Save';

  @override
  String get openError => 'Could not open config.json';

  @override
  String get saveFirst => 'Save your settings first.';

  @override
  String get checkJson => 'Check the default app for JSON files.';

  @override
  String get settingsTitle => 'Elite Ring  /  Settings';

  @override
  String get openConfig => 'Open config.json';

  @override
  String get close => 'Close';

  @override
  String get moveWindows => 'Move windows to the cursor\'s monitor';

  @override
  String get radius => 'Radius';

  @override
  String get iconSize => 'Icon size';

  @override
  String get deadZone => 'Dead zone';

  @override
  String get closeDistance => 'Close distance';

  @override
  String get defaultLayer => 'Default';

  @override
  String deleteAction(Object label) {
    return 'Delete “$label”?';
  }

  @override
  String get delete => 'Delete';

  @override
  String removeLayer(Object key) {
    return 'Remove the $key layer?';
  }

  @override
  String get useDefault => 'Use default';

  @override
  String get addAction => 'Add action';

  @override
  String get usingDefault => 'Using Default';

  @override
  String get untitled => 'Untitled';

  @override
  String get moveLayer => 'Move to layer';

  @override
  String get more => 'More actions';

  @override
  String get edit => 'Edit';

  @override
  String get up => 'Move up';

  @override
  String get down => 'Move down';

  @override
  String get removeRight => 'Remove right-click command?';

  @override
  String get remove => 'Remove';

  @override
  String get unassign => 'Unassign';

  @override
  String get setCommand => 'Set command';

  @override
  String get editCommand => 'Edit command';

  @override
  String get picker => 'Window picker';

  @override
  String unsupportedCommand(Object type) {
    return 'Unsupported command: $type';
  }

  @override
  String get ringShortcut => 'Ring shortcut';

  @override
  String get record => 'Record shortcut';

  @override
  String get reset => 'Reset shortcut';

  @override
  String get recordHint => 'Hold keyboard keys or mouse side buttons together, then release.';

  @override
  String get waiting => 'Waiting for input…';

  @override
  String get recordWarning => 'This global shortcut can block input in other apps. Modifiers can also select a ring layer.';

  @override
  String get useShortcut => 'Use shortcut';

  @override
  String get images => 'Images';

  @override
  String get executable => 'Executable';

  @override
  String get fileError => 'Could not select the file.';

  @override
  String get enterName => 'Enter a name.';

  @override
  String get chooseIcon => 'Choose an icon.';

  @override
  String get chooseType => 'Choose a launch type.';

  @override
  String get enterTarget => 'Enter a target or select Auto.';

  @override
  String get setFilter => 'Set a window filter.';

  @override
  String get enterFilter => 'Enter a target, executable, or window class.';

  @override
  String get editAction => 'Edit action';

  @override
  String get name => 'Name';

  @override
  String get browser => 'Browser';

  @override
  String readOnly(Object type) {
    return 'Read-only command: $type';
  }

  @override
  String get add => 'Add';

  @override
  String get done => 'Done';

  @override
  String get launchType => 'Launch type';

  @override
  String get auto => 'Auto';

  @override
  String get command => 'Command';

  @override
  String get appId => 'App ID';

  @override
  String get unsupported => 'Unsupported';

  @override
  String get target => 'Target';

  @override
  String get browseExe => 'Browse executables';

  @override
  String get exeName => 'Executable name';

  @override
  String get windowClass => 'Window class';

  @override
  String get filters => 'Window filters';

  @override
  String get alwaysPicker => 'Always show window picker';

  @override
  String get excludeExe => 'Excluded executables';

  @override
  String get excludeClass => 'Excluded classes';

  @override
  String get onePerLine => 'One per line';

  @override
  String get apps => 'Apps';

  @override
  String get folder => 'Folder';

  @override
  String get terminal => 'Terminal';

  @override
  String get code => 'Code';

  @override
  String get chat => 'Chat';

  @override
  String get mail => 'Mail';

  @override
  String get document => 'Document';

  @override
  String get image => 'Image';

  @override
  String get music => 'Music';

  @override
  String get video => 'Video';

  @override
  String get games => 'Games';

  @override
  String get iconPath => 'Icon code or image path';

  @override
  String get browseImages => 'Browse images';

  @override
  String get originalColors => 'Original colors';

  @override
  String get monitorError => 'Could not monitor config.json.';

  @override
  String get readError => 'Could not read config.json.';

  @override
  String get invalidConfig => 'Invalid config.json.';

  @override
  String get changed => 'config.json changed externally.';

  @override
  String get invalidAction => 'Invalid action in config.json.';

  @override
  String get invalidKeys => 'Invalid activationKeys.';

  @override
  String get noWindows => 'No Windows Detected';

  @override
  String get launchFailed => 'Application launch failed';

  @override
  String get noTarget => 'No launch target configured.';

  @override
  String get notFound => 'Application not found.';

  @override
  String get noWindow => 'The application started, but its window could not be found.';

  @override
  String get startFailed => 'The application could not be started.';

  @override
  String get invalidType => 'Invalid launch target type.';

  @override
  String get noAction => 'Action type not specified';

  @override
  String invalidActionType(Object type) {
    return 'Invalid action type: $type';
  }

  @override
  String get actionFailed => 'Action failed';
}
