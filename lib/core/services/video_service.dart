import 'package:cloud_functions/cloud_functions.dart';

class VideoService {
  static createVideo(String description, bool allowComments, String whoCanSee,
      {List<String> allowedUsers = const [],
      String? eventId,
      bool isLive = false}) async {
    return (await FirebaseFunctions.instance.httpsCallable('createVideo').call({
      'eventId': eventId ?? "",
      'description': description,
      'allowComments': allowComments,
      'whoCanSee': whoCanSee,
      'allowedUsers': allowedUsers,
      'isLive': isLive
    }))
        .data;
  }

  static stopLiveStreaming(String videoId, {String? eventId}) async {
    await FirebaseFunctions.instance
        .httpsCallable('stopLiveStreaming')
        .call({'videoId': videoId, if (eventId != null) 'eventId': eventId});
  }

  static addComment(String videoId, String comment) async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('addComment')
        .call({'videoId': videoId, 'comment': comment});
    return result.data;
  }

  static likeVideo(String videoId) async {
    await FirebaseFunctions.instance
        .httpsCallable('likeVideo')
        .call({'videoId': videoId});
  }

  static deleteVideo(String videoId) async {
    await FirebaseFunctions.instance
        .httpsCallable('deleteVideo')
        .call({'videoId': videoId});
  }

  static approveVideo(String videoId) async {
    await FirebaseFunctions.instance
        .httpsCallable('approveVideo')
        .call({'videoId': videoId});
  }

  static rejectVideo(String videoId) async {
    await FirebaseFunctions.instance
        .httpsCallable('rejectVideo')
        .call({'videoId': videoId});
  }
}
