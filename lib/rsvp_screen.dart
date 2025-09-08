// rsvp_screen.dart
import 'package:flutter/material.dart';
import 'package:rukunkita/auth_service.dart';
import 'package:rukunkita/models/event_model.dart';

class RSVPScreen extends StatefulWidget {
  final Event event;

  const RSVPScreen({super.key, required this.event});

  @override
  _RSVPScreenState createState() => _RSVPScreenState();
}

class _RSVPScreenState extends State<RSVPScreen> {
  String _attendanceStatus = 'maybe';
  int _guestCount = 0;
  final TextEditingController _commentsController = TextEditingController();
  bool _isSubmitting = false;

  void _submitRSVP() async {
    setState(() {
      _isSubmitting = true;
    });

    try {
      final rsvp = EventRSVP(
        eventId: widget.event.id,
        status: _attendanceStatus,
        guestCount: _guestCount,
        comments: _commentsController.text.isNotEmpty ? _commentsController.text : null,
      );

      final result = await AuthService.submitRSVP(rsvp);

      if (result['success'] == true) {
        Navigator.pop(context, true); // Return success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('RSVP submitted successfully!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit RSVP: ${result['message']}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit RSVP: $e')),
      );
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('RSVP for Event'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Confirm Your Attendance',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Please provide your attendance status and guest details for the event.',
              style: TextStyle(color: Colors.grey),
            ),
            SizedBox(height: 24),
            Text(
              'Your Attendance Status',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Column(
              children: [
                RadioListTile<String>(
                  title: Text('Not Going'),
                  value: 'not_going',
                  groupValue: _attendanceStatus,
                  onChanged: (value) {
                    setState(() {
                      _attendanceStatus = value!;
                    });
                  },
                ),
                RadioListTile<String>(
                  title: Text('Maybe'),
                  value: 'maybe',
                  groupValue: _attendanceStatus,
                  onChanged: (value) {
                    setState(() {
                      _attendanceStatus = value!;
                    });
                  },
                ),
                RadioListTile<String>(
                  title: Text('Going'),
                  value: 'going',
                  groupValue: _attendanceStatus,
                  onChanged: (value) {
                    setState(() {
                      _attendanceStatus = value!;
                    });
                  },
                ),
              ],
            ),
            SizedBox(height: 24),
            Text(
              'Number of Guests',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.remove),
                  onPressed: () {
                    if (_guestCount > 0) {
                      setState(() {
                        _guestCount--;
                      });
                    }
                  },
                ),
                Text(
                  '$_guestCount',
                  style: TextStyle(fontSize: 18),
                ),
                IconButton(
                  icon: Icon(Icons.add),
                  onPressed: () {
                    setState(() {
                      _guestCount++;
                    });
                  },
                ),
              ],
            ),
            SizedBox(height: 24),
            Text(
              'Additional Comments (Optional)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            TextField(
              controller: _commentsController,
              decoration: InputDecoration(
                hintText: 'Enter any additional notes or requests...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            SizedBox(height: 32),
            Center(
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitRSVP,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
                child: _isSubmitting
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text('Submit RSVP'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}