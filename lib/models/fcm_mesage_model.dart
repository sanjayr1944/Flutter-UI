import 'package:firebase_messaging/firebase_messaging.dart';

enum MessageSource { foreground, background, openedApp, initialMessage }

class FcmMessageModel {
  final String id;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime receivedAt;
  final MessageSource source;

  FcmMessageModel({
    required this.id,
    required this.title,
    required this.body,
    required this.data,
    required this.receivedAt,
    required this.source,
  });


  factory FcmMessageModel.fromRemoteMessage(
RemoteMessage message,
MessageSource source,
){
  final notification = message.notification;
  return FcmMessageModel(
      id: message.messageId ??
      DateTime.now().millisecondsSinceEpoch.toString(),
      title: notification?.title ?? message.data['title'] ?? "No Title",
      body: notification?.body ?? message.data['body'] ?? "No Content",
      data: message.data,
      receivedAt: message.sentTime ?? DateTime.now(),
      source: source);

  }

  String get sourceLabel {
    switch (source)
    {
      case MessageSource.foreground:
        return 'Foreground';
      case MessageSource.background:
        return 'Background';
      case MessageSource.openedApp:
        return 'Clicked (App in BG)';
      case MessageSource.initialMessage:
        return 'Clicked (App Terminated)';
    }
  }
}