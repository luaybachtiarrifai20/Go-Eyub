import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:rukunkita/components/chat_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  _ChatListScreenState createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<dynamic> chats = [];
  bool isLoading = true;
  Map<String, dynamic>? currentUser;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadChats();
  }

  void _loadUserData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String userJson = prefs.getString('user') ?? '{}';
    setState(() {
      currentUser = Map<String, dynamic>.from(json.decode(userJson));
    });
  }

  Future<void> _loadChats() async {
    try {
      final chatsData = await AuthService.getChats();
      print('Loaded chats: ${chatsData.length}');

      setState(() {
        chats = chatsData;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading chats: $e');
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load chats: $e')));
    }
  }

  void _showAddOptions() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.person_add),
                title: Text('New Chat'),
                onTap: () {
                  Navigator.pop(context);
                  _startNewChat();
                },
              ),
              ListTile(
                leading: Icon(Icons.group_add),
                title: Text('New Group'),
                onTap: () {
                  Navigator.pop(context);
                  _createNewGroup();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _startNewChat() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        String searchQuery = '';
        List<dynamic> searchResults = [];
        bool isSearching = false;

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('New Chat'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        labelText: 'Search by email or name',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) async {
                        setState(() {
                          searchQuery = value;
                          isSearching = true;
                        });

                        if (value.length >= 2) {
                          try {
                            final results = await AuthService.searchUsers(
                              value,
                            );
                            setState(() {
                              searchResults = results;
                              isSearching = false;
                            });
                          } catch (e) {
                            setState(() {
                              isSearching = false;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Search failed: $e')),
                            );
                          }
                        } else {
                          setState(() {
                            searchResults = [];
                            isSearching = false;
                          });
                        }
                      },
                    ),
                    SizedBox(height: 16),
                    if (isSearching) Center(child: CircularProgressIndicator()),
                    if (!isSearching && searchResults.isNotEmpty)
                      SizedBox(
                        height: 200,
                        child: ListView.builder(
                          itemCount: searchResults.length,
                          itemBuilder: (context, index) {
                            final user = searchResults[index];
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text(user['username'][0]),
                              ),
                              title: Text(user['username']),
                              subtitle: Text(user['email']),
                              onTap: () async {
                                Navigator.pop(context);
                                await _createOrOpenPrivateChat(user);
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _createOrOpenPrivateChat(Map<String, dynamic> otherUser) async {
    try {
      // Check if private chat already exists
      final existingChat = await AuthService.getPrivateChat(otherUser['id']);

      if (existingChat != null && existingChat['id'] != null) {
        // Open existing chat
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatDetailScreen(
              chat: {...existingChat, 'display_name': otherUser['username']},
            ),
          ),
        );
      } else {
        // Create new private chat
        final result = await AuthService.createPrivateChat(otherUser['id']);

        // Refresh chat list after a short delay
        Future.delayed(Duration(milliseconds: 500), () {
          _loadChats();
        });

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatDetailScreen(
              chat: {
                'id': result['chat_id'],
                'type': 'private',
                'display_name': otherUser['username'],
              },
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to start chat: $e')));
    }
  }

  void _createNewGroup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        String groupName = '';
        List<String> participantEmails = [];
        String currentEmail = '';

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('New Group'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        labelText: 'Group Name',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => groupName = value,
                    ),
                    SizedBox(height: 16),
                    TextField(
                      decoration: InputDecoration(
                        labelText: 'Add participants by email',
                        border: OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(Icons.add),
                          onPressed: () {
                            if (currentEmail.isNotEmpty &&
                                !participantEmails.contains(currentEmail)) {
                              setState(() {
                                participantEmails.add(currentEmail);
                                currentEmail = '';
                              });
                            }
                          },
                        ),
                      ),
                      onChanged: (value) => currentEmail = value,
                    ),
                    SizedBox(height: 8),
                    if (participantEmails.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Participants:'),
                          ...participantEmails
                              .map(
                                (email) => ListTile(
                                  title: Text(email),
                                  trailing: IconButton(
                                    icon: Icon(Icons.remove_circle, size: 20),
                                    onPressed: () {
                                      setState(() {
                                        participantEmails.remove(email);
                                      });
                                    },
                                  ),
                                ),
                              )
                              .toList(),
                        ],
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (groupName.isNotEmpty) {
                      try {
                        await AuthService.createChat(
                          groupName,
                          'group',
                          participantEmails,
                        );
                        Navigator.pop(context);
                        _loadChats();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Group created successfully!'),
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Failed to create group: $e')),
                        );
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Please enter a group name')),
                      );
                    }
                  },
                  child: Text('Create Group'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addParticipant(int chatId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        String email = '';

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
                    await AuthService.addParticipantsToChat(chatId, [email]);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Participant added successfully!'),
                      ),
                    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.blue[50],
            child: Row(
              children: [
                Text(
                  'Chats',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                Spacer(),
                IconButton(icon: Icon(Icons.search), onPressed: () {}),
                IconButton(icon: Icon(Icons.refresh), onPressed: _loadChats),
                IconButton(icon: Icon(Icons.add), onPressed: _showAddOptions),
              ],
            ),
          ),

          // Chat List
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator())
                : chats.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No chats yet',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Start a conversation by tapping the + button',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: chats.length,
                    itemBuilder: (context, index) {
                      final chat = chats[index];
                      return ChatListItem(
                        chat: chat,
                        onAddParticipant: chat['type'] == 'group'
                            ? () => _addParticipant(chat['id'])
                            : null,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatDetailScreen(
                                chat: chat,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class ChatListItem extends StatelessWidget {
  final Map<String, dynamic> chat;
  final VoidCallback? onAddParticipant;
  final VoidCallback onTap;

  const ChatListItem({
    super.key,
    required this.chat,
    this.onAddParticipant,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = chat['display_name'] ?? chat['name'] ?? 'Unknown Chat';
    final unreadCount = chat['unread_count'] ?? 0;
    final lastMessage = chat['last_message'] ?? 'No messages yet';
    final lastMessageTime = chat['last_message_time'] != null
        ? _formatTime(DateTime.parse(chat['last_message_time']))
        : '';

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: _getAvatarColor(displayName),
          child: Text(
            displayName[0].toUpperCase(),
            style: TextStyle(color: Colors.white),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                displayName,
                style: TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              lastMessageTime,
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
          ],
        ),
        subtitle: Row(
          children: [
            Expanded(
              child: Text(
                lastMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            if (unreadCount > 0)
              Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Color(0xFF2575FC),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  unreadCount.toString(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        // trailing: onAddParticipant != null
        //     ? IconButton(
        //         icon: Icon(Icons.person_add, size: 20),
        //         onPressed: onAddParticipant,
        //       )
        //     : null,
        onTap: onTap,
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 7) {
      return '${dateTime.day}/${dateTime.month}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'Now';
    }
  }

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
}
