import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../main.dart';

class ChatScreen extends StatefulWidget {
  final String otherId;
  final String otherName;
  final String? otherImage;

  const ChatScreen({
    super.key,
    required this.otherId,
    required this.otherName,
    this.otherImage,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  List<MessageModel> _messages = [];
  bool _isLoading = true;
  Timer? _timer;
  UserModel? _currentUser;
  UserModel? _otherUser;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _fetchMessages();
    _loadOtherUser();
    // Start periodic polling for real-time messages (every 1 second)
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _fetchMessages(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final user = await localStorageService.getUser();
    if (mounted) {
      setState(() {
        _currentUser = user;
      });
    }
  }

  Future<void> _loadOtherUser() async {
    try {
      final user = await ApiService.getUserProfile(widget.otherId);
      if (mounted) {
        setState(() {
          _otherUser = user;
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchMessages({bool silent = false}) async {
    try {
      final messages = await ApiService.getMessageHistory(widget.otherId);
      if (mounted) {
        final bool hasChanges =
            messages.length != _messages.length ||
            (messages.isNotEmpty &&
                _messages.isNotEmpty &&
                messages.last.id != _messages.last.id);

        if (!hasChanges && silent) return; // Skip rebuild if no new data

        final bool hasNewMessages = messages.length > _messages.length;

        setState(() {
          _messages = messages;
          _isLoading = false;
        });

        if (!silent) {
          _scrollToBottom();
        } else if (hasNewMessages) {
          // If silent but new message arrived, scroll only if user is at bottom
          if (_scrollController.hasClients) {
            final double offset = _scrollController.offset;
            final double maxExtent = _scrollController.position.maxScrollExtent;
            if (maxExtent - offset < 200) {
              // If within 200px of bottom
              _scrollToBottom();
            }
          }
        }
      }
    } catch (e) {
      if (!silent) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
        maxWidth: 1024,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64Image = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        await _sendMessage(imageUrl: base64Image);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
    }
  }

  Future<void> _sendMessage({String? imageUrl}) async {
    final text = _messageController.text.trim();
    if (text.isEmpty && imageUrl == null) return;

    _messageController.clear();
    try {
      await ApiService.sendMessage(
        widget.otherId,
        text.isEmpty ? null : text,
        imageUrl: imageUrl,
      );
      _fetchMessages(silent: true);
      _scrollToBottom();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to send message: $e')));
    }
  }

  Future<void> _clearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat'),
        content: const Text('Are you sure you want to clear all messages in this chat?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ApiService.clearChat(widget.otherId);
        _fetchMessages(silent: true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chat cleared')));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to clear chat: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.primary.withOpacity(0.1),
              backgroundImage:
                  (widget.otherImage != null && widget.otherImage!.isNotEmpty)
                  ? (widget.otherImage!.startsWith('data:image')
                        ? MemoryImage(
                            base64Decode(widget.otherImage!.split(',').last),
                          )
                        : NetworkImage(widget.otherImage!) as ImageProvider)
                  : null,
              child: (widget.otherImage == null || widget.otherImage!.isEmpty)
                  ? const Icon(Icons.person, size: 20, color: AppTheme.primary)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  _buildOnlineStatus(),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear') _clearChat();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Clear Chat', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isMe = message.senderId == _currentUser?.id;
                      return _buildMessageBubble(message, isMe);
                    },
                  ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  void _showFullScreenImage(String base64Image) {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: Image.memory(base64Decode(base64Image.split(',').last)),
              ),
            ),
            Positioned(
              top: 40,
              left: 20,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe) {
    final senderImage = isMe
        ? _currentUser?.profileImagePath
        : widget.otherImage;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) _buildAvatar(senderImage),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.7,
              ),
              decoration: BoxDecoration(
                color: isMe ? AppTheme.primary : AppTheme.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMe ? 16 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.imageUrl != null)
                    GestureDetector(
                      onTap: () => _showFullScreenImage(message.imageUrl!),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            base64Decode(message.imageUrl!.split(',').last),
                            key: ValueKey('msg_img_${message.id}'),
                            height: 180,
                            width: 180,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  if (message.text != null && message.text!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        message.text!,
                        style: TextStyle(
                          color: isMe ? Colors.white : AppTheme.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(
                      color: isMe ? Colors.white70 : AppTheme.textSecondary,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isMe) _buildAvatar(senderImage),
        ],
      ),
    );
  }

  Widget _buildAvatar(String? imageUrl) {
    return CircleAvatar(
      radius: 14,
      backgroundColor: AppTheme.primary.withOpacity(0.1),
      backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
          ? (imageUrl.startsWith('data:image')
                ? MemoryImage(base64Decode(imageUrl.split(',').last))
                : NetworkImage(imageUrl) as ImageProvider)
          : null,
      child: (imageUrl == null || imageUrl.isEmpty)
          ? const Icon(Icons.person, size: 16, color: AppTheme.primary)
          : null,
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -2),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_photo_alternate,
                  color: AppTheme.primary,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                    hintText: 'Type a message...',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => _sendMessage(),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnlineStatus() {
    if (_otherUser == null) return const SizedBox.shrink();
    
    final bool isOnline = _otherUser!.isOnline;
    final DateTime? lastSeen = _otherUser!.lastSeen;
    
    bool effectivelyOnline = isOnline;
    if (lastSeen != null) {
      final diff = DateTime.now().difference(lastSeen).inMinutes;
      if (diff > 3) effectivelyOnline = false;
    }

    return Text(
      effectivelyOnline ? 'Online' : 'Offline',
      style: TextStyle(
        fontSize: 12, 
        color: effectivelyOnline ? AppTheme.success : AppTheme.textSecondary,
        fontWeight: effectivelyOnline ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  String _formatTime(DateTime date) {
    return "${date.hour}:${date.minute.toString().padLeft(2, '0')}";
  }
}
