import 'package:flutter/material.dart';
import 'package:gemini_chat_app/services/gemini_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final GeminiService _service = GeminiService();

  bool _isLoading = false;

  List<Map<String, dynamic>> _message = [];
  String? _error;

  static const int _maxHistoryMessages = 20;

  Future<void> _sendMessage() async {
    final prompt = _controller.text.trim();

    if (prompt.isEmpty || _isLoading) return;

    setState(() {
      _message.add({
        "role": "user",
        "parts": [
          {"text": prompt},
        ],
      });
      _isLoading = true;
      _error = null;
    });
    _controller.clear();

    try {
      final recentHistory = _message.length > _maxHistoryMessages
          ? _message.sublist(_message.length - _maxHistoryMessages)
          : List<Map<String, dynamic>>.from(_message);
      final reply = await _service.sendPrompt(recentHistory);
      //To stop the unneeded loading animation
      if (!mounted) return;

      setState(() {
        _message.add({
          "role": "model",
          "parts": [
            {'text': reply},
          ],
        });
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        if (_message.isNotEmpty && _message.last['role'] == 'user') {
          _controller.text = prompt;
          _error = e.toString().replaceFirst("Exception : ", "");
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _extractMessageText(Map<String, dynamic> message) {
    final parts = message['parts'] as List?;
    if (parts == null || parts.isEmpty) return "";

    final firstPart = parts.first;

    if (firstPart is Map<String, dynamic> && firstPart['text'] is String) {
      return firstPart['text'] as String;
    }
    return "";
  }

  @override
  void dispose() {
    _service.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("GEMINI AI CHAT"),
        actions: [
          IconButton(
            tooltip: "New Chat",
            onPressed: _isLoading
                ? null
                : () => setState(() {
                    _message.clear();
                    _error = null;
                    _controller.clear();
                  }),
            icon: Icon(Icons.new_label),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _message.isEmpty
                  ? Center(child: Text("Ask Me Anything!"))
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: _message.length,
                      itemBuilder: (context, index) {
                        final message = _message[_message.length - 1 - index];
                        final isUser = message['role'] == 'user';
                        final messageText = _extractMessageText(message);
                        return Align(
                          alignment: isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.8,
                            ),
                            margin: EdgeInsets.only(bottom: 12),
                            padding: EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isUser ? Colors.deepPurple : Colors.grey,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: SelectableText(messageText),
                          ),
                        );
                      },
                    ),
            ),
            if (_isLoading) const LinearProgressIndicator(),

            if (_error != null)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 17, vertical: 8),
                child: Text(_error!, style: TextStyle(color: Colors.red)),
              ),
            Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: "Enter Your Prompt...",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  IconButton(
                    onPressed: _isLoading ? null : _sendMessage,
                    icon: Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
