// import 'package:elite_ring/app_manager.dart';

// abstract final class CommandExecutor {
//   static void execute(String command, List<String> args) {

//     print("Execute $command");

//     // appManager.show();
    
//     // if (command.startsWith('http://') || command.startsWith('https://')) {
//     //   // URLを開く
//     //   // await launchUrl(Uri.parse(command), mode: LaunchMode.externalApplication);
//     // } else if (Directory(command).existsSync()) {
//     //   // フォルダを開く
//     //   await Process.start('explorer', [command]);
//     // } else {
//     //   // コマンド実行
//     //   try {
//     //     await Process.start('cmd', ['/c', command], runInShell: true);
//     //   } catch (e) {
//     //     debugPrint('Command failed: $e');
//     //   }
//     // }
//   }
// }

// abstract class ActionCommand {

// }

// class ExplorerCommand extends ActionCommand {

// }