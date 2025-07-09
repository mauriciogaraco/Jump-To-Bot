// lib/models/chat_setting.dart

class ChatSetting {
  final int? id;
  final String? chatName;
  final String? chatId;
  final String? botToken;
  final int? userId;

  ChatSetting({
    this.id,
    this.chatName,
    this.chatId,
    this.botToken,
    this.userId,
  });

  factory ChatSetting.fromJson(Map<String, dynamic> json) {
    return ChatSetting(
      id: json['id'] as int?,
      chatName: json['chatName'] as String?,
      chatId: json['chatId'] as String?,
      botToken: json['botToken'] as String?,
      userId: json['userId'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (chatName != null) 'chatName': chatName,
      if (chatId != null) 'chatId': chatId,
      if (botToken != null) 'botToken': botToken,
      // normalmente no envías ni id ni userId al crear/actualizar desde el cliente
    };
  }
}
