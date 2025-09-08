import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:rukunkita/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatDetailScreen extends StatefulWidget {
  final Map<String, dynamic> chat;

  const ChatDetailScreen({super.key, required this.chat});

  @override
  _ChatDetailScreenState createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  List<dynamic> messages = [];
  TextEditingController messageController = TextEditingController();
  bool isLoading = true;
  Map<String, dynamic>? currentUser;
  final ScrollController _scrollController = ScrollController();
  int _firstUnreadMessageIndex = -1;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadMessages();
    _markMessagesAsRead();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _loadUserData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String userJson = prefs.getString('user') ?? '{}';
    setState(() {
      currentUser = Map<String, dynamic>.from(json.decode(userJson));
    });
  }

  // Method untuk menentukan status pesan berdasarkan last_read
  MessageStatus _getMessageStatus(Map<String, dynamic> message) {
    if (currentUser == null || message['user_id'] != currentUser!['id']) {
      return MessageStatus.sent;
    }

    final status = message['status'] ?? 'sent';

    switch (status) {
      case 'read':
        return MessageStatus.read;
      case 'delivered':
        return MessageStatus.delivered;
      case 'failed':
        return MessageStatus.failed;
      case 'sent':
      default:
        return MessageStatus.sent;
    }
  }

  Future<void> _loadMessages() async {
    try {
      final messagesData = await AuthService.getChatMessages(widget.chat['id']);

      // Get message status untuk pesan yang dikirim oleh user
      final messageStatus = await AuthService.getMessageStatus(
        widget.chat['id'],
      );

      // Create map untuk easy lookup
      final statusMap = {};
      for (var status in messageStatus) {
        statusMap[status['message_id']] = status['status'];
      }

      // Attach status to messages
      final messagesWithStatus = messagesData.map((message) {
        if (currentUser != null && message['user_id'] == currentUser!['id']) {
          message['status'] = statusMap[message['id']] ?? 'sent';
        }
        return message;
      }).toList();

      setState(() {
        messages = messagesWithStatus;
        isLoading = false;
      });

      _findFirstUnreadMessage();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToAppropriatePosition();
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load messages: $e')));
    }
  }

  void _findFirstUnreadMessage() {
    if (currentUser == null) return;

    final currentUserId = currentUser!['id'];
    for (int i = 0; i < messages.length; i++) {
      final message = messages[i];
      // Asumsikan pesan belum dibaca jika dibuat oleh orang lain dan kita belum baca
      if (message['user_id'] != currentUserId) {
        _firstUnreadMessageIndex = i;
        break;
      }
    }
  }

  void _scrollToAppropriatePosition() {
    if (_scrollController.hasClients) {
      if (_firstUnreadMessageIndex != -1) {
        // Scroll ke pesan pertama yang belum dibaca
        _scrollController.jumpTo(
          _scrollController.position.maxScrollExtent -
              (_firstUnreadMessageIndex * 100.0), // Estimasi tinggi pesan
        );
      } else {
        // Scroll ke paling bawah (pesan terbaru)
        _scrollController.jumpTo(_scrollController.position.minScrollExtent);
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.minScrollExtent,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _markMessagesAsRead() async {
    try {
      await AuthService.markMessagesAsRead(widget.chat['id']);
    } catch (e) {
      print('Failed to mark messages as read: $e');
    }
  }

  Future<void> _sendMessage() async {
    final content = messageController.text.trim();
    if (content.isEmpty) return;

    try {
      await AuthService.sendMessage(widget.chat['id'], content);
      messageController.clear();
      _loadMessages(); // Refresh messages

      // Auto scroll ke bawah setelah kirim pesan
      _scrollToBottom();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to send message: $e')));
    }
  }

  void _showChatInfo() {
    if (widget.chat['type'] == 'group') {
      _showGroupInfo();
    } else {
      _showUserInfo();
    }
  }

  void _showUserInfo() async {
    try {
      // Get the other participant's ID
      final participants = await AuthService.getChatParticipants(
        widget.chat['id'],
      );
      final otherParticipant = participants.firstWhere(
        (p) => p['id'] != currentUser?['id'],
        orElse: () => participants.isNotEmpty ? participants[0] : {},
      );

      if (otherParticipant.isNotEmpty) {
        final userProfile = await AuthService.getUserProfile(
          otherParticipant['id'],
        );

        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (BuildContext context) {
            return UserInfoBottomSheet(user: userProfile, chat: widget.chat);
          },
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load user info: $e')));
    }
  }

  void _showGroupInfo() async {
    try {
      final chatInfo = await AuthService.getChatInfo(widget.chat['id']);
      final participants = await AuthService.getChatParticipants(
        widget.chat['id'],
      );

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (BuildContext context) {
          return GroupInfoBottomSheet(
            chat: chatInfo,
            participants: participants,
            currentUser: currentUser,
          );
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load group info: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        widget.chat['display_name'] ?? widget.chat['name'] ?? 'Chat';

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: _showChatInfo,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(displayName),
              if (widget.chat['type'] == 'group')
                Text(
                  'Group • ${messages.length} messages',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
                ),
            ],
          ),
        ),
        actions: [
          IconButton(icon: Icon(Icons.info_outline), onPressed: _showChatInfo),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator())
                : messages.isEmpty
                ? Center(
                    child: Text(
                      'No messages yet\nStart the conversation!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    reverse: false,
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isMe =
                          currentUser != null &&
                          message['user_id'] == currentUser!['id'];

                      return MessageBubble(
                        message: message,
                        isMe: isMe,
                        isUnread: index == _firstUnreadMessageIndex,
                        status: _getMessageStatus(message), // Pass status here
                      );
                    },
                  ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Padding(
      padding: EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: messageController,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onSubmitted: (value) => _sendMessage(),
            ),
          ),
          SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: Color(0xFF2575FC),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(Icons.send, color: Colors.white),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }
}

// Bottom Sheet untuk User Info
class UserInfoBottomSheet extends StatelessWidget {
  final Map<String, dynamic> user;
  final Map<String, dynamic> chat;

  const UserInfoBottomSheet({
    super.key,
    required this.user,
    required this.chat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            backgroundColor: _getAvatarColor(user['username']),
            radius: 40,
            child: Text(
              user['username'][0].toUpperCase(),
              style: TextStyle(fontSize: 30, color: Colors.white),
            ),
          ),
          SizedBox(height: 16),
          Text(
            user['username'],
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(user['email'], style: TextStyle(color: Colors.grey[600])),
          SizedBox(height: 16),
          Divider(),
          ListTile(
            leading: Icon(Icons.email),
            title: Text('Email'),
            subtitle: Text(user['email']),
          ),
          ListTile(
            leading: Icon(Icons.person),
            title: Text('Username'),
            subtitle: Text(user['username']),
          ),
          ListTile(
            leading: Icon(Icons.calendar_today),
            title: Text('Member since'),
            subtitle: Text(_formatDate(DateTime.parse(user['created_at']))),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

// Bottom Sheet untuk Group Info
// Bottom Sheet untuk Group Info - Tambahkan fitur add participant untuk admin
class GroupInfoBottomSheet extends StatefulWidget {
  final Map<String, dynamic> chat;
  final List<dynamic> participants;
  final Map<String, dynamic>? currentUser;

  const GroupInfoBottomSheet({
    super.key,
    required this.chat,
    required this.participants,
    this.currentUser,
  });

  @override
  _GroupInfoBottomSheetState createState() => _GroupInfoBottomSheetState();
}

class _GroupInfoBottomSheetState extends State<GroupInfoBottomSheet> {
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkIfAdmin();
  }

  void _checkIfAdmin() {
    if (widget.currentUser != null) {
      final currentUserId = widget.currentUser!['id'];
      final currentParticipant = widget.participants.firstWhere(
        (p) => p['id'] == currentUserId,
        orElse: () => {},
      );

      setState(() {
        _isAdmin = currentParticipant['role'] == 'admin';
      });
    }
  }

  void _removeParticipant(int participantId) async {
    // Hanya admin yang bisa remove participant
    if (!_isAdmin) return;

    final participant = widget.participants.firstWhere(
      (p) => p['id'] == participantId,
      orElse: () => {},
    );

    if (participant.isEmpty) return;

    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Remove Participant'),
          content: Text(
            'Are you sure you want to remove ${participant['username']} from the group?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text('Remove'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      try {
        await AuthService.removeParticipant(widget.chat['id'], participantId);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Participant removed successfully!')),
        );
        _refreshParticipants();
      } catch (e) {
        print('Error removing participant: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to remove participant: $e')),
        );
      }
    }
  }

  void _addParticipant() async {
    String email = '';

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Add Participant'),
          content: TextField(
            decoration: InputDecoration(
              labelText: 'Email Address',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => email = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (email.isNotEmpty) {
                  try {
                    await AuthService.addParticipantsToChat(widget.chat['id'], [
                      email,
                    ]);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Participant added successfully!'),
                      ),
                    );
                    // Refresh participants list
                    _refreshParticipants();
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to add participant: $e')),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Please enter an email address')),
                  );
                }
              },
              child: Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _refreshParticipants() async {
    try {
      final updatedParticipants = await AuthService.getChatParticipants(
        widget.chat['id'],
      );
      setState(() {
        widget.participants.clear();
        widget.participants.addAll(updatedParticipants);
      });
    } catch (e) {
      print('Failed to refresh participants: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            backgroundColor: _getAvatarColor(widget.chat['name']),
            radius: 40,
            child: Text(
              widget.chat['name'][0].toUpperCase(),
              style: TextStyle(fontSize: 30, color: Colors.white),
            ),
          ),
          SizedBox(height: 16),
          Text(
            widget.chat['name'],
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            '${widget.participants.length} participants',
            style: TextStyle(color: Colors.grey[600]),
          ),
          SizedBox(height: 16),
          Divider(),

          // Add Participant Button (hanya untuk admin)
          if (_isAdmin)
            ListTile(
              leading: Icon(Icons.person_add, color: Colors.blue),
              title: Text(
                'Add Participant',
                style: TextStyle(color: Colors.blue),
              ),
              onTap: _addParticipant,
            ),

          ListTile(
            leading: Icon(Icons.group),
            title: Text('Group Name'),
            subtitle: Text(widget.chat['name']),
          ),
          ListTile(
            leading: Icon(Icons.person),
            title: Text('Created by'),
            subtitle: Text(widget.chat['created_by_name'] ?? 'Unknown'),
          ),
          ListTile(
            leading: Icon(Icons.people),
            title: Text('Participants'),
            subtitle: Text('${widget.participants.length} members'),
          ),
          SizedBox(height: 16),
          Text(
            'Participants',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.participants.length,
              itemBuilder: (context, index) {
                final participant = widget.participants[index];
                final isCurrentUser =
                    participant['id'] == widget.currentUser?['id'];

                return ListTile(
                  leading: CircleAvatar(
                    child: Text(participant['username'][0]),
                  ),
                  title: Row(
                    children: [
                      Text(participant['username']),
                      if (isCurrentUser)
                        Text(' (You)', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                  subtitle: Text(participant['email']),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (participant['role'] == 'admin')
                        Chip(
                          label: Text('Admin', style: TextStyle(fontSize: 12)),
                          backgroundColor: Colors.blue[50],
                        ),
                      if (_isAdmin &&
                          participant['role'] != 'admin' &&
                          !isCurrentUser)
                        IconButton(
                          icon: Icon(
                            Icons.remove_circle,
                            color: Colors.red,
                            size: 20,
                          ),
                          onPressed: () =>
                              _removeParticipant(participant['id']),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }
}

// Helper function untuk avatar color
Color _getAvatarColor(String name) {
  final colors = [
    Color(0xFF2575FC),
    Color(0xFF6A11CB),
    Colors.green[700]!,
    Colors.orange[700]!,
    Colors.purple[700]!,
    Colors.teal[700]!,
    Colors.pink[700]!,
    Colors.indigo[700]!,
  ];
  return colors[name.hashCode % colors.length];
}

class MessageBubble extends StatelessWidget {
  final Map<String, dynamic> message;
  final bool isMe;
  final bool isUnread;
  final MessageStatus status; // Tambahkan status parameter

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.isUnread = false,
    this.status = MessageStatus.sent, // Default status
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: isMe
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.7,
            ),
            margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isMe ? Color(0xFF2575FC) : Colors.grey[200],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Text(
                    message['username'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[700],
                      fontSize: 12,
                    ),
                  ),
                SizedBox(height: 4),
                Text(
                  message['content'],
                  style: TextStyle(color: isMe ? Colors.white : Colors.black),
                ),
                SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatTime(DateTime.parse(message['created_at'])),
                      style: TextStyle(
                        color: isMe ? Colors.white70 : Colors.grey[600],
                        fontSize: 10,
                      ),
                    ),
                    if (isMe) SizedBox(width: 4),
                    if (isMe)
                      _buildStatusIcon(), // Hanya tampilkan untuk pesan sendiri
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusIcon() {
    switch (status) {
      case MessageStatus.sent:
        return Icon(Icons.check, size: 14, color: Colors.grey[400]);
      case MessageStatus.delivered:
        return Icon(Icons.check, size: 14, color: Colors.grey[400]);
      case MessageStatus.read:
        return Icon(Icons.check, size: 14, color: Colors.blue[300]);
      case MessageStatus.failed:
        return Icon(Icons.error_outline, size: 14, color: Colors.red);
    }
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

// Enum untuk status pesan
enum MessageStatus {
  sent, // Terkirim (centang abu)
  delivered, // Terkirim (centang abu) - untuk konsistensi
  read, // Dibaca (centang biru)
  failed, // Gagal (icon error)
}
