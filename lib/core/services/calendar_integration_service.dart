import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as calendar;
import 'package:http/http.dart' as http;

class GoogleAuth {
  static final _scopes = [calendar.CalendarApi.calendarScope];

  static Future<calendar.CalendarApi> getCalendarApi() async {
    final googleSignIn = GoogleSignIn(scopes: _scopes);
    final account = await googleSignIn.signIn();
    final auth = await account!.authentication;

    final client = GoogleAuthClient(auth);
    return calendar.CalendarApi(client);
  }
}

class GoogleAuthClient extends http.BaseClient {
  final GoogleSignInAuthentication _auth;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._auth);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    request.headers['Authorization'] = 'Bearer ${_auth.accessToken}';
    return _client.send(request);
  }

  @override
  void close() {
    _client.close();
  }
}

class CalendarService {
  static Future<void> addEventToCalendar(
    String summary,
    DateTime startTime,
    DateTime endTime,
    String description,
    String attendeeEmail,
  ) async {
    final calendarApi = await GoogleAuth.getCalendarApi();

    final event = calendar.Event()
      ..summary = summary
      ..description = description
      ..start = calendar.EventDateTime(dateTime: startTime, timeZone: 'UTC')
      ..end = calendar.EventDateTime(dateTime: endTime, timeZone: 'UTC')
      ..attendees = [calendar.EventAttendee(email: attendeeEmail)];

    await calendarApi.events.insert(event, 'primary');
  }
}
