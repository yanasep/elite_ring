import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja')
  ];

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get system;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load config.json.'**
  String get loadError;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard local changes?'**
  String get discard;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @reload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save.'**
  String get saveFailed;

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save config.json.'**
  String get saveError;

  /// No description provided for @conflict.
  ///
  /// In en, this message translates to:
  /// **'Conflicting edits in config.json.'**
  String get conflict;

  /// No description provided for @distanceError.
  ///
  /// In en, this message translates to:
  /// **'Close distance must exceed the dead zone.'**
  String get distanceError;

  /// No description provided for @ring.
  ///
  /// In en, this message translates to:
  /// **'Ring'**
  String get ring;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @rightClick.
  ///
  /// In en, this message translates to:
  /// **'Right-click'**
  String get rightClick;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @openError.
  ///
  /// In en, this message translates to:
  /// **'Could not open config.json'**
  String get openError;

  /// No description provided for @saveFirst.
  ///
  /// In en, this message translates to:
  /// **'Save your settings first.'**
  String get saveFirst;

  /// No description provided for @checkJson.
  ///
  /// In en, this message translates to:
  /// **'Check the default app for JSON files.'**
  String get checkJson;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Elite Ring  /  Settings'**
  String get settingsTitle;

  /// No description provided for @openConfig.
  ///
  /// In en, this message translates to:
  /// **'Open config.json'**
  String get openConfig;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @moveWindows.
  ///
  /// In en, this message translates to:
  /// **'Move windows to the cursor\'s monitor'**
  String get moveWindows;

  /// No description provided for @radius.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get radius;

  /// No description provided for @iconSize.
  ///
  /// In en, this message translates to:
  /// **'Icon size'**
  String get iconSize;

  /// No description provided for @deadZone.
  ///
  /// In en, this message translates to:
  /// **'Dead zone'**
  String get deadZone;

  /// No description provided for @closeDistance.
  ///
  /// In en, this message translates to:
  /// **'Close distance'**
  String get closeDistance;

  /// No description provided for @defaultLayer.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultLayer;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete “{label}”?'**
  String deleteAction(Object label);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @removeLayer.
  ///
  /// In en, this message translates to:
  /// **'Remove the {key} layer?'**
  String removeLayer(Object key);

  /// No description provided for @useDefault.
  ///
  /// In en, this message translates to:
  /// **'Use default'**
  String get useDefault;

  /// No description provided for @addAction.
  ///
  /// In en, this message translates to:
  /// **'Add action'**
  String get addAction;

  /// No description provided for @usingDefault.
  ///
  /// In en, this message translates to:
  /// **'Using Default'**
  String get usingDefault;

  /// No description provided for @untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// No description provided for @moveLayer.
  ///
  /// In en, this message translates to:
  /// **'Move to layer'**
  String get moveLayer;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get more;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @up.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get up;

  /// No description provided for @down.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get down;

  /// No description provided for @removeRight.
  ///
  /// In en, this message translates to:
  /// **'Remove right-click command?'**
  String get removeRight;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @unassign.
  ///
  /// In en, this message translates to:
  /// **'Unassign'**
  String get unassign;

  /// No description provided for @setCommand.
  ///
  /// In en, this message translates to:
  /// **'Set command'**
  String get setCommand;

  /// No description provided for @editCommand.
  ///
  /// In en, this message translates to:
  /// **'Edit command'**
  String get editCommand;

  /// No description provided for @picker.
  ///
  /// In en, this message translates to:
  /// **'Window picker'**
  String get picker;

  /// No description provided for @unsupportedCommand.
  ///
  /// In en, this message translates to:
  /// **'Unsupported command: {type}'**
  String unsupportedCommand(Object type);

  /// No description provided for @ringShortcut.
  ///
  /// In en, this message translates to:
  /// **'Ring shortcut'**
  String get ringShortcut;

  /// No description provided for @record.
  ///
  /// In en, this message translates to:
  /// **'Record shortcut'**
  String get record;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset shortcut'**
  String get reset;

  /// No description provided for @recordHint.
  ///
  /// In en, this message translates to:
  /// **'Hold keyboard keys or mouse side buttons together, then release.'**
  String get recordHint;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for input…'**
  String get waiting;

  /// No description provided for @recordWarning.
  ///
  /// In en, this message translates to:
  /// **'This global shortcut can block input in other apps. Modifiers can also select a ring layer.'**
  String get recordWarning;

  /// No description provided for @useShortcut.
  ///
  /// In en, this message translates to:
  /// **'Use shortcut'**
  String get useShortcut;

  /// No description provided for @images.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get images;

  /// No description provided for @executable.
  ///
  /// In en, this message translates to:
  /// **'Executable'**
  String get executable;

  /// No description provided for @fileError.
  ///
  /// In en, this message translates to:
  /// **'Could not select the file.'**
  String get fileError;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get enterName;

  /// No description provided for @chooseIcon.
  ///
  /// In en, this message translates to:
  /// **'Choose an icon.'**
  String get chooseIcon;

  /// No description provided for @chooseType.
  ///
  /// In en, this message translates to:
  /// **'Choose a launch type.'**
  String get chooseType;

  /// No description provided for @enterTarget.
  ///
  /// In en, this message translates to:
  /// **'Enter a target or select Auto.'**
  String get enterTarget;

  /// No description provided for @setFilter.
  ///
  /// In en, this message translates to:
  /// **'Set a window filter.'**
  String get setFilter;

  /// No description provided for @enterFilter.
  ///
  /// In en, this message translates to:
  /// **'Enter a target, executable, or window class.'**
  String get enterFilter;

  /// No description provided for @editAction.
  ///
  /// In en, this message translates to:
  /// **'Edit action'**
  String get editAction;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @browser.
  ///
  /// In en, this message translates to:
  /// **'Browser'**
  String get browser;

  /// No description provided for @readOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only command: {type}'**
  String readOnly(Object type);

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @launchType.
  ///
  /// In en, this message translates to:
  /// **'Launch type'**
  String get launchType;

  /// No description provided for @auto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get auto;

  /// No description provided for @command.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get command;

  /// No description provided for @appId.
  ///
  /// In en, this message translates to:
  /// **'App ID'**
  String get appId;

  /// No description provided for @unsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported'**
  String get unsupported;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @browseExe.
  ///
  /// In en, this message translates to:
  /// **'Browse executables'**
  String get browseExe;

  /// No description provided for @exeName.
  ///
  /// In en, this message translates to:
  /// **'Executable name'**
  String get exeName;

  /// No description provided for @windowClass.
  ///
  /// In en, this message translates to:
  /// **'Window class'**
  String get windowClass;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Window filters'**
  String get filters;

  /// No description provided for @alwaysPicker.
  ///
  /// In en, this message translates to:
  /// **'Always show window picker'**
  String get alwaysPicker;

  /// No description provided for @excludeExe.
  ///
  /// In en, this message translates to:
  /// **'Excluded executables'**
  String get excludeExe;

  /// No description provided for @excludeClass.
  ///
  /// In en, this message translates to:
  /// **'Excluded classes'**
  String get excludeClass;

  /// No description provided for @onePerLine.
  ///
  /// In en, this message translates to:
  /// **'One per line'**
  String get onePerLine;

  /// No description provided for @apps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get apps;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// No description provided for @terminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get terminal;

  /// No description provided for @code.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get code;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @mail.
  ///
  /// In en, this message translates to:
  /// **'Mail'**
  String get mail;

  /// No description provided for @document.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get document;

  /// No description provided for @image.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get image;

  /// No description provided for @music.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get music;

  /// No description provided for @video.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get video;

  /// No description provided for @games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get games;

  /// No description provided for @iconPath.
  ///
  /// In en, this message translates to:
  /// **'Icon code or image path'**
  String get iconPath;

  /// No description provided for @browseImages.
  ///
  /// In en, this message translates to:
  /// **'Browse images'**
  String get browseImages;

  /// No description provided for @originalColors.
  ///
  /// In en, this message translates to:
  /// **'Original colors'**
  String get originalColors;

  /// No description provided for @monitorError.
  ///
  /// In en, this message translates to:
  /// **'Could not monitor config.json.'**
  String get monitorError;

  /// No description provided for @readError.
  ///
  /// In en, this message translates to:
  /// **'Could not read config.json.'**
  String get readError;

  /// No description provided for @invalidConfig.
  ///
  /// In en, this message translates to:
  /// **'Invalid config.json.'**
  String get invalidConfig;

  /// No description provided for @changed.
  ///
  /// In en, this message translates to:
  /// **'config.json changed externally.'**
  String get changed;

  /// No description provided for @invalidAction.
  ///
  /// In en, this message translates to:
  /// **'Invalid action in config.json.'**
  String get invalidAction;

  /// No description provided for @invalidKeys.
  ///
  /// In en, this message translates to:
  /// **'Invalid activationKeys.'**
  String get invalidKeys;

  /// No description provided for @noWindows.
  ///
  /// In en, this message translates to:
  /// **'No Windows Detected'**
  String get noWindows;

  /// No description provided for @launchFailed.
  ///
  /// In en, this message translates to:
  /// **'Application launch failed'**
  String get launchFailed;

  /// No description provided for @noTarget.
  ///
  /// In en, this message translates to:
  /// **'No launch target configured.'**
  String get noTarget;

  /// No description provided for @notFound.
  ///
  /// In en, this message translates to:
  /// **'Application not found.'**
  String get notFound;

  /// No description provided for @noWindow.
  ///
  /// In en, this message translates to:
  /// **'The application started, but its window could not be found.'**
  String get noWindow;

  /// No description provided for @startFailed.
  ///
  /// In en, this message translates to:
  /// **'The application could not be started.'**
  String get startFailed;

  /// No description provided for @invalidType.
  ///
  /// In en, this message translates to:
  /// **'Invalid launch target type.'**
  String get invalidType;

  /// No description provided for @noAction.
  ///
  /// In en, this message translates to:
  /// **'Action type not specified'**
  String get noAction;

  /// No description provided for @invalidActionType.
  ///
  /// In en, this message translates to:
  /// **'Invalid action type: {type}'**
  String invalidActionType(Object type);

  /// No description provided for @actionFailed.
  ///
  /// In en, this message translates to:
  /// **'Action failed'**
  String get actionFailed;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'ja': return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
