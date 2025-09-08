import 'package:flutter/material.dart';
import 'package:rukunkita/create_event_screen.dart';
import 'package:rukunkita/event_detail_screen.dart';
import 'package:rukunkita/events_screen.dart';
import 'package:rukunkita/models/event_model.dart';
import 'package:rukunkita/rsvp_confirmation_screen.dart';
import 'package:rukunkita/rsvp_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import 'register_screen.dart';
import 'dart:math'; // buat animasi gelombang

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Community App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: Colors.white,
      ),
      // Mulai dari splash screen
      // Add to the routes in main.dart
      // Add to the routes in main.dart
      routes: {
        '/': (context) => SplashScreen(),
        '/login': (context) => LoginScreen(),
        '/register': (context) => RegisterScreen(),
        '/home': (context) => HomeScreen(),
        '/events': (context) => EventsScreen(),
        '/event-detail': (context) {
          final event = ModalRoute.of(context)!.settings.arguments as Event;
          return EventDetailScreen(event: event);
        },
        '/rsvp': (context) {
          final event = ModalRoute.of(context)!.settings.arguments as Event;
          return RSVPScreen(event: event);
        },
        '/rsvp-confirmation': (context) {
          final args =
              ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>;
          return RSVPConfirmationScreen(
            status: args['status'],
            guestCount: args['guestCount'],
          );
        },
        '/create-event': (context) => CreateEventScreen(), // NEW
      },
    );
  }

  static Future<bool> checkLoginStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String token = prefs.getString('token') ?? '';
    return token.isNotEmpty;
  }
}

/// Splash screen dengan animasi gelombang
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // Delay 3 detik lalu cek login status
    Future.delayed(const Duration(seconds: 3), () async {
      bool loggedIn = await MyApp.checkLoginStatus();
      if (!mounted) return; // pastikan widget masih ada
      if (loggedIn) {
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        Navigator.pushReplacementNamed(context, '/login');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: WavePainter(_controller.value),
            child: Center(
              child: Text(
                "Go Eyub",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[800],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Custom painter untuk gelombang
class WavePainter extends CustomPainter {
  final double animationValue;

  WavePainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    _drawWave(
      canvas,
      size,
      color: Colors.blueAccent.withOpacity(0.6),
      waveHeight: 25,
      waveLength: size.width / 1.2,
      phaseShift: 0,
    );

    _drawWave(
      canvas,
      size,
      color: Colors.lightBlue.withOpacity(0.6),
      waveHeight: 35,
      waveLength: size.width / 1.5,
      phaseShift: pi / 2,
    );
  }

  void _drawWave(
    Canvas canvas,
    Size size, {
    required Color color,
    required double waveHeight,
    required double waveLength,
    required double phaseShift,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);

    double speed = animationValue * 2 * pi;

    for (double x = 0; x <= size.width; x++) {
      double y =
          size.height / 1.5 +
          sin((x / waveLength * 2 * pi) + speed + phaseShift) * waveHeight;
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant WavePainter oldDelegate) => true;
}
