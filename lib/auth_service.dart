import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:rukunkita/models/event_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http_parser/http_parser.dart';

class AuthService {
  static const String baseUrl = "http://localhost:3000";

  static Future<Map<String, dynamic>> register(
    String username,
    String email,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'username': username,
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 201) {
      return {'success': true, 'message': 'Registration successful'};
    } else {
      return {'success': false, 'message': json.decode(response.body)['error']};
    }
  }

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final responseData = json.decode(response.body);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', responseData['token']);
      await prefs.setString('user', json.encode(responseData['user']));

      return {'success': true, 'user': responseData['user']};
    } else {
      return {'success': false, 'message': json.decode(response.body)['error']};
    }
  }

  static Future<void> logout(BuildContext context) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');

    // Navigate to login screen dengan menghapus semua halaman sebelumnya
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil('/login', (Route<dynamic> route) => false);
  }

  // auth_service.dart - Tambahkan fungsi berikut
  static Future<List<dynamic>> getPosts() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/posts'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load posts');
    }
  }

  static Future<Map<String, dynamic>> createPost(
    String content,
    String category,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');
    final String userJson = prefs.getString('user') ?? '{}';
    final Map<String, dynamic> user = json.decode(userJson);

    final response = await http.post(
      Uri.parse('$baseUrl/posts'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        'user_id': user['id'],
        'content': content,
        'category': category,
      }),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create post');
    }
  }

  // auth_service.dart - Tambahkan fungsi berikut
  static Future<Map<String, dynamic>> likePost(int postId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');
    final String userJson = prefs.getString('user') ?? '{}';
    final Map<String, dynamic> user = json.decode(userJson);

    final response = await http.post(
      Uri.parse('$baseUrl/posts/$postId/like'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'user_id': user['id']}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to like post');
    }
  }

  static Future<List<dynamic>> getComments(int postId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/posts/$postId/comments'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load comments');
    }
  }

  static Future<Map<String, dynamic>> addComment(
    int postId,
    String content,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');
    final String userJson = prefs.getString('user') ?? '{}';
    final Map<String, dynamic> user = json.decode(userJson);

    final response = await http.post(
      Uri.parse('$baseUrl/posts/$postId/comments'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'user_id': user['id'], 'content': content}),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to add comment');
    }
  }

  // auth_service.dart - Tambahkan fungsi berikut untuk marketplace
  static Future<List<dynamic>> getMarketplaceItems() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/marketplace'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load marketplace items');
    }
  }

  // auth_service.dart - Update createMarketplaceItem untuk handle gambar
  static Future<Map<String, dynamic>> createMarketplaceItem(
    String title,
    String price,
    String category,
    String description,
    List<int>? imageBytes,
    String? imageFileName,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');
    final String userJson = prefs.getString('user') ?? '{}';
    final Map<String, dynamic> user = json.decode(userJson);

    // Create multipart request
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/marketplace'),
    );

    // Add headers
    request.headers['Authorization'] = 'Bearer $token';

    // Add fields
    request.fields['user_id'] = user['id'].toString();
    request.fields['title'] = title;
    request.fields['price'] = price;
    request.fields['category'] = category;
    request.fields['description'] = description;
    String extension = imageFileName!.split('.').last.toLowerCase();
    String mimeType = (extension == 'png') ? 'png' : 'jpeg';

    // Add image if provided
    if (imageBytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: imageFileName,
          contentType: MediaType('image', mimeType),
        ),
      );
    }

    try {
      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      // Debug: Print the response to see what's coming back
      if (kDebugMode) {
        print('Marketplace response: $responseData');
        print('Status code: ${response.statusCode}');
      }

      if (response.statusCode == 201) {
        return json.decode(responseData);
      } else {
        // Try to parse as JSON, but if it fails, handle the HTML response
        try {
          final errorData = json.decode(responseData);
          throw Exception(
            'Failed to create marketplace item: ${errorData['error']}',
          );
        } catch (e) {
          // If it's HTML, provide a more helpful error message
          throw Exception(
            'Server error: Received HTML instead of JSON. Check server URL and endpoint.',
          );
        }
      }
    } catch (e) {
      throw Exception('Failed to create marketplace item: $e');
    }
  }

  // Fungsi untuk mendapatkan URL gambar lengkap
  static String getImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return '';
    }

    if (imagePath.startsWith('http')) {
      return imagePath;
    }

    return '$baseUrl$imagePath';
  }

  // auth_service.dart - Fix getChats method
  static Future<List<dynamic>> getChats() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    // print('Fetching chats from: $baseUrl/chats');
    // print('Token: ${token != null ? "exists" : "null"}');

    final response = await http.get(
      Uri.parse('$baseUrl/chats'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    // print('Response status: ${response.statusCode}');
    // print('Response body: ${response.body}');

    if (response.statusCode == 200) {
      final responseData = json.decode(response.body);

      // Pastikan responseData adalah List
      if (responseData is List) {
        return responseData;
      } else if (responseData is Map) {
        // Jika server mengembalikan Map bukan List, handle error
        print('ERROR: Server returned Map instead of List: $responseData');
        throw Exception('Server returned invalid data format');
      } else {
        throw Exception('Invalid response format from server');
      }
    } else {
      throw Exception('Failed to load chats. Status: ${response.statusCode}');
    }
  }

  static Future<List<dynamic>> getChatMessages(int chatId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/chats/$chatId/messages'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load messages');
    }
  }

  static Future<Map<String, dynamic>> sendMessage(
    int chatId,
    String content,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.post(
      Uri.parse('$baseUrl/chats/$chatId/messages'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'content': content}),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to send message');
    }
  }

  static Future<Map<String, dynamic>> createChat(
    String name,
    String type,
    List<String> participantEmails,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.post(
      Uri.parse('$baseUrl/chats'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        'name': name,
        'type': type,
        'participant_emails': participantEmails,
      }),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create chat');
    }
  }

  static Future<Map<String, dynamic>> addParticipantsToChat(
    int chatId,
    List<String> emails,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.post(
      Uri.parse('$baseUrl/chats/$chatId/participants'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'emails': emails}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to add participants');
    }
  }

  // auth_service.dart - Add WhatsApp-like chat methods

  static Future<List<dynamic>> searchUsers(String query) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse(
        '$baseUrl/users/search?query=${Uri.encodeQueryComponent(query)}',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to search users');
    }
  }

  static Future<Map<String, dynamic>?> getPrivateChat(int otherUserId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/chats/private/$otherUserId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final result = json.decode(response.body);
      if (result is Map<String, dynamic>) {
        return result;
      }
      return null;
    } else {
      throw Exception('Failed to check private chat');
    }
  }

  static Future<Map<String, dynamic>> createPrivateChat(int otherUserId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.post(
      Uri.parse('$baseUrl/chats/private'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'other_user_id': otherUserId}),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create private chat');
    }
  }

  static Future<List<dynamic>> getChatParticipants(int chatId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/chats/$chatId/participants'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load chat participants');
    }
  }

  // auth_service.dart - Tambahkan method markMessagesAsRead
  static Future<void> markMessagesAsRead(int chatId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.post(
      Uri.parse('$baseUrl/chats/$chatId/read'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to mark messages as read');
    }
  }

  // auth_service.dart - Add new methods
  static Future<Map<String, dynamic>> getUserProfile(int userId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/users/$userId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load user profile');
    }
  }

  static Future<Map<String, dynamic>> getChatInfo(int chatId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/chats/$chatId/info'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load chat info');
    }
  }

  // auth_service.dart - Pastikan method removeParticipant aktif
  static Future<Map<String, dynamic>> removeParticipant(
    int chatId,
    int participantId,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.delete(
      Uri.parse('$baseUrl/chats/$chatId/participants/$participantId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to remove participant: ${response.statusCode}');
    }
  }

  // auth_service.dart - Add method to get unread messages info
  static Future<List<dynamic>> getUnreadMessagesInfo(int chatId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/chats/$chatId/unread-info'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load unread messages info');
    }
  }

  // auth_service.dart - Add method to get message status
  static Future<List<dynamic>> getMessageStatus(int chatId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/chats/$chatId/message-status'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load message status');
    }
  }

  // auth_service.dart - Update getEvents method
  static Future<List<dynamic>> getEvents() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/events'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load events: ${response.statusCode}');
    }
  }

  static Future<Map<String, dynamic>> getEventDetails(int eventId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('$baseUrl/events/$eventId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load event details');
    }
  }

  static Future<Map<String, dynamic>> submitRSVP(EventRSVP rsvp) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');
    final String userJson = prefs.getString('user') ?? '{}';
    final Map<String, dynamic> user = json.decode(userJson);

    final response = await http.post(
      Uri.parse('$baseUrl/events/${rsvp.eventId}/rsvp'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        'user_id': user['id'],
        'status': rsvp.status,
        'guest_count': rsvp.guestCount,
        'comments': rsvp.comments,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return {'success': true, 'data': json.decode(response.body)};
    } else {
      return {'success': false, 'message': 'Failed to submit RSVP'};
    }
  }

  static Future<Map<String, dynamic>> getEventRSVP(int eventId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');
    final String userJson = prefs.getString('user') ?? '{}';
    final Map<String, dynamic> user = json.decode(userJson);

    final response = await http.get(
      Uri.parse('$baseUrl/events/$eventId/rsvp'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else if (response.statusCode == 404) {
      return {'exists': false};
    } else {
      throw Exception('Failed to get RSVP status');
    }
  }

  // Add to AuthService class in auth_service.dart
  static Future<Map<String, dynamic>> createEvent(
    String title,
    DateTime date,
    String time,
    String location,
    String description,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    final response = await http.post(
      Uri.parse('$baseUrl/events'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        'title': title,
        'date': date.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
        'time': time,
        'location': location,
        'description': description,
      }),
    );

    if (response.statusCode == 201) {
      return {'success': true, 'data': json.decode(response.body)};
    } else {
      return {'success': false, 'message': json.decode(response.body)['error']};
    }
  }
}
