// post_item.dart
import 'package:flutter/material.dart';

class PostItem extends StatelessWidget {
  final Map<String, dynamic> post;
  final bool isPostLiked;
  final Function() onLike;
  final Function() onComment;
  final Function() onPostTap;

  const PostItem({
    super.key,
    required this.post,
    required this.isPostLiked,
    required this.onLike,
    required this.onComment,
    required this.onPostTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: Color(0xFFDEE1E6),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF171A1F).withOpacity(0.08),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post Header (User info)
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Color(0xFF2575FC),
                radius: 16,
                child: Text(
                  post['username'] != null && post['username'].isNotEmpty
                      ? post['username'][0].toUpperCase()
                      : "U",
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post['username'] ?? 'Unknown User',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF171A1F),
                      ),
                    ),
                    Text(
                      post['created_at'] != null
                          ? _formatDate(post['created_at'])
                          : 'Recently',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF565D6D),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.more_vert, size: 20),
                onPressed: () {},
              ),
            ],
          ),
          SizedBox(height: 12),

          // Post Content
          GestureDetector(
            onTap: onPostTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post['content'] ?? '',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF171A1F),
                  ),
                ),
                SizedBox(height: 8),
                if (post['category'] != null)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(0xFF2575FC).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      post['category'],
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF2575FC),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 12),

          // Post Stats (Likes, Comments)
          Row(
            children: [
              Icon(Icons.favorite, size: 16, color: Colors.red),
              SizedBox(width: 4),
              Text(
                '${post['likes'] ?? 0}',
                style: TextStyle(fontSize: 12, color: Color(0xFF565D6D)),
              ),
              SizedBox(width: 16),
              Icon(Icons.chat_bubble_outline, size: 16, color: Colors.grey),
              SizedBox(width: 4),
              Text(
                '${post['comments'] ?? 0}',
                style: TextStyle(fontSize: 12, color: Color(0xFF565D6D)),
              ),
            ],
          ),
          SizedBox(height: 8),

          // Post Actions (Like, Comment)
          Divider(height: 1),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onLike,
                  icon: Icon(
                    isPostLiked ? Icons.favorite : Icons.favorite_border,
                    color: isPostLiked ? Colors.red : Colors.grey.shade600,
                    size: 18,
                  ),
                  label: Text(
                    'Like',
                    style: TextStyle(
                      color: isPostLiked ? Colors.red : Colors.grey.shade600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: onComment,
                  icon: Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.grey.shade600,
                    size: 18,
                  ),
                  label: Text(
                    'Comment',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inSeconds < 60) {
        return 'Just now';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateString;
    }
  }
}