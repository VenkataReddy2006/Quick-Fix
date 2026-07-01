class MessageModel {
  final String? id;
  final String senderId;
  final String receiverId;
  final String? text;
  final String? imageUrl;
  final DateTime timestamp;
  final bool read;

  MessageModel({
    this.id,
    required this.senderId,
    required this.receiverId,
    this.text,
    this.imageUrl,
    required this.timestamp,
    this.read = false,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
        id: json['_id'] ?? json['id'],
        senderId: json['senderId'],
        receiverId: json['receiverId'],
        text: json['text'],
        imageUrl: json['imageUrl'],
        timestamp: DateTime.parse(json['timestamp']),
        read: json['read'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'receiverId': receiverId,
        'text': text,
        'imageUrl': imageUrl,
      };
}

class ConversationModel {
  final String otherId;
  final String otherUserName;
  final String? otherUserImage;
  final String otherUserRole;
  final String lastMessage;
  final DateTime lastMessageTime;
  final bool unread;

  ConversationModel({
    required this.otherId,
    required this.otherUserName,
    this.otherUserImage,
    required this.otherUserRole,
    required this.lastMessage,
    required this.lastMessageTime,
    this.unread = false,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) => ConversationModel(
        otherId: json['otherId'],
        otherUserName: json['otherUserName'],
        otherUserImage: json['otherUserImage'],
        otherUserRole: json['otherUserRole'],
        lastMessage: json['lastMessage'],
        lastMessageTime: DateTime.parse(json['lastMessageTime']),
        unread: json['unread'] ?? false,
      );
}
