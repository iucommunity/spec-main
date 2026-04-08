import 'package:spectraven/core/models/collaborator.dart';
import 'package:spectraven/core/models/expense_model.dart';
import 'package:spectraven/core/models/task_model.dart';

class EventModel {
  String id;
  String userId;
  String category;
  String visibility;
  String name;
  String description;
  DateTime start, end;
  double budget;
  bool isCustomVenue;
  List<String> imageUrls;
  List<Ticket> tickets;
  List<ExpenseModel> expenses;
  List<TaskModel> tasks;
  List<Collaborator> collaborators;
  String status;
  int? maxTicketsPerUser;
  int? minAttendancePercent;
  String? venueId;
  String? venueTitle;
  String? cateringId;
  int? cateringIndex;
  String? decorationId;
  int? decorationPackIndex;
  String? payType;
  String? fullAddress;
  double? latitude;
  double? longitude;
  String? contractAddress;
  int attendeeCount;
  List<RecentAttendee> recentAttendees;
  bool isOnline;
  EventModel(
      {this.id = "",
      required this.userId,
      required this.isCustomVenue,
      required this.category,
      required this.visibility,
      required this.name,
      required this.description,
      required this.start,
      required this.budget,
      required this.end,
      required this.imageUrls,
      required this.status,
      this.tickets = const [],
      this.expenses = const [],
      this.tasks = const [],
      this.collaborators = const [],
      this.payType,
      this.maxTicketsPerUser,
      this.minAttendancePercent,
      this.venueId,
      this.venueTitle,
      this.cateringId,
      this.cateringIndex,
      this.decorationId,
      this.decorationPackIndex,
      this.fullAddress,
      this.latitude,
      this.longitude,
      this.contractAddress,
      this.attendeeCount = 0,
      this.recentAttendees = const [],
      this.isOnline = false});
  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'category': category,
      'visibility': visibility,
      'pay_type': payType,
      'name': name,
      'description': description,
      'start': start,
      'end': end,
      'budget': budget,
      'image_urls': imageUrls,
      'venue_id': venueId,
      'venue_title': venueTitle,
      'is_custom_venue': isCustomVenue,
      'catering_id': cateringId,
      'catering_index': cateringIndex,
      'decoration_id': decorationId,
      'decoration_pack_index': decorationPackIndex,
      'full_address': fullAddress,
      'latitude': latitude,
      'longitude': longitude,
      'contract_address': contractAddress,
      'max_tickets_per_user': maxTicketsPerUser,
      'min_attendance_percent': minAttendancePercent,
      'is_online': isOnline,
    };
  }

  factory EventModel.fromMap(Map<String, dynamic> map, String id) {
    return EventModel(
        id: id,
        userId: map['user_id'],
        isCustomVenue: map['is_custom_venue'] ?? false,
        category: map['category'],
        visibility: map['visibility'],
        tickets: ((map['tickets'] ?? []) as List)
            .map((pack) => Ticket.fromMap(pack))
            .toList(),
        expenses: ((map['expenses'] ?? []) as List)
            .map((expense) => ExpenseModel.fromMap(expense))
            .toList(),
        tasks: ((map['tasks'] ?? []) as List)
            .map((task) => TaskModel.fromMap(task))
            .toList(),
        collaborators: ((map['collaborators'] ?? []) as List)
            .map((collaborator) => Collaborator.fromMap(collaborator))
            .toList(),
        status: map['status'] ?? 'editable',
        payType: map['pay_type'],
        name: map['name'],
        description: map['description'],
        start: map['start']?.toDate() ?? DateTime.now(),
        end: map['end']?.toDate() ?? DateTime.now(),
        maxTicketsPerUser: map['max_tickets_per_user'],
        minAttendancePercent: map['min_attendance_percent'],
        budget: (map['budget'] ?? 0).toDouble(),
        imageUrls: List<String>.from(map['image_urls'] ?? []),
        venueId: map['venue_id'],
        venueTitle: map['venue_title'],
        cateringId: map['catering_id'],
        cateringIndex: map['catering_index'],
        decorationId: map['decoration_id'],
        decorationPackIndex: map['decoration_pack_index'],
        fullAddress: map['full_address'],
        latitude: map['latitude'],
        longitude: map['longitude'],
        contractAddress: map['contract_address'],
        attendeeCount: map['attendee_count'] ?? 0,
        recentAttendees: ((map['recent_attendees'] ?? []) as List)
            .map((a) => RecentAttendee.fromMap(Map<String, dynamic>.from(a)))
            .toList(),
        isOnline: map['is_online'] ?? false);
  }
}

class RecentAttendee {
  final String id;
  final String avatarUrl;
  final String firstName;

  RecentAttendee({
    required this.id,
    required this.avatarUrl,
    required this.firstName,
  });

  factory RecentAttendee.fromMap(Map<String, dynamic> map) {
    return RecentAttendee(
      id: map['id'] ?? '',
      avatarUrl: map['avatar_url'] ?? '',
      firstName: map['first_name'] ?? '',
    );
  }
}

class Ticket {
  double? price;
  int quantity;
  String description;
  Ticket({
    required this.price,
    required this.quantity,
    this.description = '',
  });
  Map<String, dynamic> toMap() {
    return {
      'price': price,
      'quantity': quantity,
      'description': description,
    };
  }

  factory Ticket.fromMap(Map<String, dynamic> map) {
    return Ticket(
      price: map['price']?.toDouble(),
      quantity: map['quantity'],
      description: map['description'] ?? '',
    );
  }
}
