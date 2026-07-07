import 'package:win_toast/win_toast.dart';

Future showToast(String title, String message) {
  final xml =
      """
<?xml version="1.0" encoding="UTF-8"?>
<toast launch="action=viewConversation&amp;conversationId=9813">
   <visual>
      <binding template="ToastGeneric">
         <text>$title</text>
         <text>$message</text>
      </binding>
   </visual>
</toast>
  """;
  return WinToast.instance().showCustomToast(xml: xml);
}
