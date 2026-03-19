import 'dart:convert';
import 'package:http/http.dart' as http;

class BotChatService {
  Future<String> sendMessage(String message) async {
    try {
      print('in bot service');
      final response = await http.post(
        Uri.parse("https://predicto-backend-43oh.onrender.com/chat"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"message": message}),
      );

      print(response.body);

      final data = jsonDecode(response.body);
      return data["response"];
    } catch (e) {
      print(e);
      return e.toString();
    }
  }
}
