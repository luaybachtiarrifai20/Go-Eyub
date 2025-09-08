// rsvp_confirmation_screen.dart
import 'package:flutter/material.dart';
import 'package:rukunkita/events_screen.dart';

class RSVPConfirmationScreen extends StatelessWidget {
  final String status;
  final int guestCount;

  const RSVPConfirmationScreen({
    super.key,
    required this.status,
    required this.guestCount,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('RSVP Confirmed'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 64,
            ),
            SizedBox(height: 24),
            Text(
              'Your RSVP has been successfully recorded!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Attending: ',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(status == 'going' ? 'Yes' : status == 'maybe' ? 'Maybe' : 'No'),
              ],
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Guests: ',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('$guestCount'),
              ],
            ),
            SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => EventsScreen()),
                  (route) => false,
                );
              },
              child: Text('Back to Events'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}