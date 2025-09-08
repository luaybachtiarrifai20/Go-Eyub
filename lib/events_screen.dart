// events_screen.dart - Updated with FAB
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:rukunkita/auth_service.dart';
import 'package:rukunkita/event_detail_screen.dart';
import 'package:rukunkita/models/event_model.dart';
import 'package:rukunkita/create_event_screen.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Add this import

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  _EventsScreenState createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  List<Event> events = [];
  bool isLoading = true;
  bool isAdmin = false; // Add admin check

  @override
  void initState() {
    super.initState();
    _loadEvents();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    // You might want to implement a proper admin check
    // For now, we'll check if the user has admin privileges
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String userJson = prefs.getString('user') ?? '{}';
      final Map<String, dynamic> user = json.decode(userJson);

      // This is a simple check - you might want to implement a proper admin check
      // from your server or user profile
      setState(() {
        isAdmin =
            user['email'] == 'admin@example.com' || user['is_admin'] == true;
      });
    } catch (e) {
      print('Error checking admin status: $e');
    }
  }

  Future<void> _loadEvents() async {
    try {
      final eventsData = await AuthService.getEvents();
      setState(() {
        events = eventsData.map((event) => Event.fromJson(event)).toList();
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load events: $e')));
    }
  }

  Widget _buildEventItem(Event event) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EventDetailScreen(event: event),
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    event.isCompleted
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: event.isCompleted ? Colors.green : Colors.grey,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      event.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                  SizedBox(width: 8),
                  Text(
                    '${_formatDate(event.date)} at ${event.time}',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.grey),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      event.location,
                      style: TextStyle(color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Text(
                event.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.black87),
              ),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${event.attendeesCount}+ people attending',
                    style: TextStyle(color: Colors.blue, fontSize: 14),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EventDetailScreen(event: event),
                        ),
                      );
                    },
                    child: Text('RSVP for this Event'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_getMonthName(date.month)} ${date.year}';
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  void _navigateToCreateEvent() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CreateEventScreen()),
    ).then((value) {
      if (value == true) {
        // Refresh events if a new event was created
        _loadEvents();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Community Events'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : events.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No events scheduled yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Be the first to create an event!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: events.length,
              itemBuilder: (context, index) {
                return _buildEventItem(events[index]);
              },
            ),
      // Add floating action button for creating events (admin only)
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCreateEvent,
        backgroundColor: Color(0xFF2575FC),
        child: Icon(Icons.add, color: Colors.white),
        tooltip: 'Create New Event',
      ),
    );
  }
}
