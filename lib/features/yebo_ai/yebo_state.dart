import 'package:spectraven/features/yebo_ai/yebo_message.dart';

class YeboState {
  List<YeboMessage> _messages = [];
  bool _isLoading = false;
  List<YeboMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  void clear() {
    _messages = [];
  }

  void addMessage(YeboMessage message) {
    _messages.insert(0, message);
  }

  void setLoading(bool value) {
    _isLoading = value;
  }
}
