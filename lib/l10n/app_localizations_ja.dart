// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get language => '言語';

  @override
  String get system => 'システム設定に従う';

  @override
  String get settings => '設定';

  @override
  String get refresh => '再読み込み';

  @override
  String get exit => '終了';

  @override
  String get loadError => 'config.json を読み込めませんでした。';

  @override
  String get discard => '編集中の変更を破棄しますか？';

  @override
  String get cancel => 'キャンセル';

  @override
  String get reload => '再読み込み';

  @override
  String get saveFailed => '保存できませんでした。';

  @override
  String get saveError => 'config.json を保存できませんでした。';

  @override
  String get conflict => 'config.json の変更が競合しています。';

  @override
  String get distanceError => '閉じる距離はデッドゾーンより大きくしてください。';

  @override
  String get ring => 'リング';

  @override
  String get actions => 'アクション';

  @override
  String get rightClick => '右クリック';

  @override
  String get apply => '適用';

  @override
  String get save => '保存';

  @override
  String get openError => 'config.json を開けませんでした';

  @override
  String get saveFirst => '先に設定を保存してください。';

  @override
  String get checkJson => 'JSON ファイルの既定のアプリを確認してください。';

  @override
  String get settingsTitle => 'Elite Ring  /  設定';

  @override
  String get openConfig => 'config.json を開く';

  @override
  String get close => '閉じる';

  @override
  String get moveWindows => 'カーソルのあるモニターにウィンドウを移動';

  @override
  String get radius => '半径';

  @override
  String get iconSize => 'アイコンのサイズ';

  @override
  String get deadZone => 'デッドゾーン';

  @override
  String get closeDistance => '閉じる距離';

  @override
  String get defaultLayer => '標準';

  @override
  String deleteAction(Object label) {
    return '「$label」を削除しますか？';
  }

  @override
  String get delete => '削除';

  @override
  String removeLayer(Object key) {
    return '$key レイヤーを削除しますか？';
  }

  @override
  String get useDefault => '標準に戻す';

  @override
  String get addAction => 'アクションを追加';

  @override
  String get usingDefault => '標準を使用中';

  @override
  String get untitled => '無題';

  @override
  String get moveLayer => '別のレイヤーに移動';

  @override
  String get more => 'その他の操作';

  @override
  String get edit => '編集';

  @override
  String get up => '上へ移動';

  @override
  String get down => '下へ移動';

  @override
  String get removeRight => '右クリックのコマンドを解除しますか？';

  @override
  String get remove => '解除';

  @override
  String get unassign => '割り当てを解除';

  @override
  String get setCommand => 'コマンドを設定';

  @override
  String get editCommand => 'コマンドを編集';

  @override
  String get picker => 'ウィンドウ選択';

  @override
  String unsupportedCommand(Object type) {
    return '未対応のコマンド: $type';
  }

  @override
  String get ringShortcut => 'リング表示キー';

  @override
  String get record => 'ショートカットを記録';

  @override
  String get reset => '初期設定に戻す';

  @override
  String get recordHint => '割り当てるキーやマウスのサイドボタンを同時に押してから離してください。';

  @override
  String get waiting => '入力待ち…';

  @override
  String get recordWarning => 'このショートカットは他のアプリの入力を妨げる場合があります。修飾キーはリングのレイヤー選択にも使われます。';

  @override
  String get useShortcut => 'この入力を使う';

  @override
  String get images => '画像';

  @override
  String get executable => '実行ファイル';

  @override
  String get fileError => 'ファイルを選択できませんでした。';

  @override
  String get enterName => '名前を入力してください。';

  @override
  String get chooseIcon => 'アイコンを選択してください。';

  @override
  String get chooseType => '起動方法を選択してください。';

  @override
  String get enterTarget => '起動先を入力するか「自動」を選択してください。';

  @override
  String get setFilter => 'ウィンドウの絞り込み条件を設定してください。';

  @override
  String get enterFilter => '起動先、実行ファイル名、ウィンドウクラスのいずれかを入力してください。';

  @override
  String get editAction => 'アクションを編集';

  @override
  String get name => '名前';

  @override
  String get browser => 'ブラウザー';

  @override
  String readOnly(Object type) {
    return '読み取り専用コマンド: $type';
  }

  @override
  String get add => '追加';

  @override
  String get done => '完了';

  @override
  String get launchType => '起動方法';

  @override
  String get auto => '自動';

  @override
  String get command => 'コマンド';

  @override
  String get appId => 'アプリ ID';

  @override
  String get unsupported => '未対応';

  @override
  String get target => '起動先';

  @override
  String get browseExe => '実行ファイルを参照';

  @override
  String get exeName => '実行ファイル名';

  @override
  String get windowClass => 'ウィンドウクラス';

  @override
  String get filters => 'ウィンドウの絞り込み';

  @override
  String get alwaysPicker => '常にウィンドウ選択画面を表示';

  @override
  String get excludeExe => '除外する実行ファイル';

  @override
  String get excludeClass => '除外するウィンドウクラス';

  @override
  String get onePerLine => '1 行に 1 件';

  @override
  String get apps => 'アプリ';

  @override
  String get folder => 'フォルダー';

  @override
  String get terminal => 'ターミナル';

  @override
  String get code => 'コード';

  @override
  String get chat => 'チャット';

  @override
  String get mail => 'メール';

  @override
  String get document => '文書';

  @override
  String get image => '画像';

  @override
  String get music => '音楽';

  @override
  String get video => '動画';

  @override
  String get games => 'ゲーム';

  @override
  String get iconPath => 'アイコンコードまたは画像パス';

  @override
  String get browseImages => '画像を参照';

  @override
  String get originalColors => '元の色を使用';

  @override
  String get monitorError => 'config.json の変更を監視できませんでした。';

  @override
  String get readError => 'config.json を読み取れませんでした。';

  @override
  String get invalidConfig => 'config.json の形式が正しくありません。';

  @override
  String get changed => '外部で config.json が変更されました。';

  @override
  String get invalidAction => 'config.json のアクションが不正です。';

  @override
  String get invalidKeys => 'ショートカットの設定が不正です。';

  @override
  String get noWindows => 'ウィンドウが見つかりません';

  @override
  String get launchFailed => 'アプリを起動できませんでした';

  @override
  String get noTarget => '起動先が設定されていません。';

  @override
  String get notFound => 'アプリが見つかりません。';

  @override
  String get noWindow => 'アプリは起動しましたが、ウィンドウが見つかりませんでした。';

  @override
  String get startFailed => 'アプリを起動できませんでした。';

  @override
  String get invalidType => '起動方法が不正です。';

  @override
  String get noAction => 'アクションの種類が未指定です';

  @override
  String invalidActionType(Object type) {
    return 'アクションの種類が不正です: $type';
  }

  @override
  String get actionFailed => 'アクションを実行できませんでした';
}
