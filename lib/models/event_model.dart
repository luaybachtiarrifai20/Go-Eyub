// event_model.dart
class Event {
  final int id;
  final String title;
  final DateTime date;
  final String time;
  final String location;
  final String description;
  final int attendeesCount;
  final bool isCompleted;
  final String imageUrl;

  Event({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    required this.location,
    required this.description,
    required this.attendeesCount,
    required this.isCompleted,
    this.imageUrl = '',
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    // Handle different types for isCompleted (bool or int)
    bool isCompleted;
    if (json['is_completed'] is bool) {
      isCompleted = json['is_completed'];
    } else if (json['is_completed'] is int) {
      isCompleted = json['is_completed'] == 1;
    } else {
      isCompleted = false;
    }

    // Handle different types for attendees_count
    int attendeesCount;
    if (json['attendees_count'] is int) {
      attendeesCount = json['attendees_count'];
    } else if (json['attendees_count'] is String) {
      attendeesCount = int.tryParse(json['attendees_count']) ?? 0;
    } else {
      attendeesCount = 0;
    }

    return Event(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      title: json['title']?.toString() ?? '',
      date: DateTime.parse(json['date']?.toString() ?? DateTime.now().toString()),
      time: json['time']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      attendeesCount: attendeesCount,
      isCompleted: isCompleted,
      imageUrl: json['image_url']?.toString() ?? '',
    );
  }
}

class EventRSVP {
  final int eventId;
  final String status; // 'going', 'maybe', 'not_going'
  final int guestCount;
  final String? comments;

  EventRSVP({
    required this.eventId,
    required this.status,
    this.guestCount = 0,
    this.comments,
  });

  Map<String, dynamic> toJson() {
    return {
      'event_id': eventId,
      'status': status,
      'guest_count': guestCount,
      'comments': comments,
    };
  }

  factory EventRSVP.fromJson(Map<String, dynamic> json) {
    return EventRSVP(
      eventId: json['event_id'],
      status: json['status'],
      guestCount: json['guest_count'] ?? 0,
      comments: json['comments'],
    );
  }
}
