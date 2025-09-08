import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:rukunkita/chat_screen.dart';
import 'package:rukunkita/components/comment_bottom_sheet.dart';
import 'package:rukunkita/components/post_item.dart';
import 'package:rukunkita/events_screen.dart';
import 'package:rukunkita/post_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';
import 'marketplace_screen.dart';

// Update the HomeScreen class in home_screen.dart
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? user;
  int _currentIndex = 0;

  // Add EventsScreen to the pages list
  final List<Widget> _pages = [
    HomeContent(), // Halaman beranda
    MarketplaceScreen(), // Halaman marketplace
    ChatListScreen(), // Halaman chat
    EventsScreen(), // Halaman events - NEW
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String userJson = prefs.getString('user') ?? '{}';
    setState(() {
      user = Map<String, dynamic>.from(json.decode(userJson));
    });
  }

  void _logout() async {
    await AuthService.logout(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentIndex == 0
              ? 'Home'
              : _currentIndex == 1
                  ? 'Marketplace'
                  : _currentIndex == 2
                      ? 'Chat'
                      : 'Events', // NEW
        ),
        titleTextStyle: TextStyle(
          fontSize: 18,
          height: 1.7,
          fontWeight: FontWeight.w600,
          color: Color(0xFF171A1F),
        ),
        actions: [IconButton(icon: Icon(Icons.logout), onPressed: _logout)],
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'Marketplace',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Events'), // NEW
        ],
        selectedItemColor: Color(0xFF2575FC),
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
      ),
    );
  }
}

// Widget untuk konten halaman home
class HomeContent extends StatefulWidget {
  @override
  _HomeContentState createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  final List<String> categories = [
    'All Posts',
    'Traveling',
    'Eatery',
    'General Info',
    'Discussion',
  ];

  String selectedCategory = 'All Posts';
  List<dynamic> posts = [];
  bool isLoading = true;
  Map<int, bool> showComments = {};
  Map<int, List<dynamic>> postComments = {};
  Map<int, bool> isLiked = {};

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  void _showCommentsBottomSheet(int postId, int commentCount) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          CommentBottomSheet(postId: postId, initialCommentCount: commentCount),
    );
  }

  Future<void> _loadPosts() async {
    try {
      final postsData = await AuthService.getPosts();
      setState(() {
        posts = postsData;
        isLoading = false;

        for (var post in posts) {
          final postId = post['id'];
          showComments[postId] = false;
          postComments[postId] = [];
          isLiked[postId] = false;
        }
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load posts: $e')));
    }
  }

  void _toggleCategory(String category) {
    setState(() {
      selectedCategory = category;
    });
  }

  void _toggleComments(int postId) {
    setState(() {
      showComments[postId] = !(showComments[postId] ?? false);

      // Load comments if showing for the first time
      if (showComments[postId] == true &&
          (postComments[postId]?.isEmpty ?? true)) {
        _loadComments(postId);
      }
    });
  }

  Future<void> _loadComments(int postId) async {
    try {
      final comments = await AuthService.getComments(postId);
      setState(() {
        postComments[postId] = comments;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load comments: $e')));
    }
  }

  Future<void> _likePost(int postId, int currentLikes) async {
    try {
      final result = await AuthService.likePost(postId);
      setState(() {
        // Update like status and count
        isLiked[postId] = result['liked'];
        // Find the post and update likes count
        for (var i = 0; i < posts.length; i++) {
          if (posts[i]['id'] == postId) {
            posts[i]['likes'] = result['likes'];
            break;
          }
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to like post: $e')));
    }
  }

  void _addNewPost() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        String content = '';
        String category = 'General Info';

        return AlertDialog(
          title: Text('Create New Post'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: InputDecoration(
                    labelText: 'What\'s on your mind?',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                  onChanged: (value) => content = value,
                ),
                SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: categories.where((cat) => cat != 'All Posts').map((
                    String category,
                  ) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      category = newValue;
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (content.isNotEmpty) {
                  try {
                    final newPost = await AuthService.createPost(
                      content,
                      category,
                    );
                    setState(() {
                      posts.insert(0, newPost);
                      final newPostId = newPost['id'];
                      showComments[newPostId] = false;
                      postComments[newPostId] = [];
                      isLiked[newPostId] = false;
                    });
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Post created successfully!')),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to create post: $e')),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Please enter some content')),
                  );
                }
              },
              child: Text('Post'),
            ),
          ],
        );
      },
    );
  }

  void _addComment(int postId, String content) async {
    if (content.isEmpty) return;

    try {
      final newComment = await AuthService.addComment(postId, content);
      setState(() {
        if (postComments[postId] == null) {
          postComments[postId] = [];
        }
        postComments[postId]!.add(newComment);

        // Update comments count in the post
        for (var i = 0; i < posts.length; i++) {
          if (posts[i]['id'] == postId) {
            posts[i]['comments'] = (posts[i]['comments'] ?? 0) + 1;
            break;
          }
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to add comment: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Filter posts sesuai kategori
    List<dynamic> filteredPosts = selectedCategory == 'All Posts'
        ? posts
        : posts.where((p) => p['category'] == selectedCategory).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewPost,
        backgroundColor: Color(0xFF2575FC),
        child: Icon(Icons.add),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((category) {
                final bool isActive = category == selectedCategory;
                return GestureDetector(
                  onTap: () => _toggleCategory(category),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: isActive
                              ? Color(0xFF2575FC)
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: isActive ? Color(0xFF2575FC) : Color(0xFF565D6D),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Divider(),

          // Info Banner
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12),
            margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Color(0xFFFFF8F6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: Colors.black87),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Group creation is exclusive to RT leaders.',
                    style: TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                ),
              ],
            ),
          ),
          Divider(),

          // Post Content
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator())
                : filteredPosts.isEmpty
                ? Center(child: Text('No posts in this category.'))
                : ListView.builder(
                    itemCount: filteredPosts.length,
                    itemBuilder: (context, index) {
                      final post = filteredPosts[index];
                      final postId = post['id'];

                      return PostItem(
                        post: post,
                        isPostLiked: isLiked[postId] ?? false,
                        onLike: () => _likePost(postId, post['likes'] ?? 0),
                        onComment: () => _showCommentsBottomSheet(
                          postId,
                          post['comments'] ?? 0,
                        ),
                        onPostTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) =>
                                  PostDetailScreen(post: post),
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
