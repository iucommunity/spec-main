import 'package:cloud_functions/cloud_functions.dart';

class VideoService {
  // For uploaded videos (promotional/feed content)
  static uploadVideo(String description, bool allowComments, String whoCanSee,
      {List<String> allowedUsers = const [], String? eventId, required String type}) async {
    return (await FirebaseFunctions.instance.httpsCallable('uploadVideo').call({
      'eventId': eventId ?? "",
      'description': description,
      'allowComments': allowComments,
      'whoCanSee': whoCanSee,
      'allowedUsers': allowedUsers,
      'type': type // 'promotional' or 'feed'
    }))
        .data;
  }

  // For live streams (real-time event broadcasts)
  static createLiveStream(String description, bool allowComments, String whoCanSee,
      {List<String> allowedUsers = const [], required String eventId}) async {
    return (await FirebaseFunctions.instance.httpsCallable('createLiveStream').call({
      'eventId': eventId,
      'description': description,
      'allowComments': allowComments,
      'whoCanSee': whoCanSee,
      'allowedUsers': allowedUsers,
    }))
        .data;
  }

  static stopLiveStreaming(String streamId, {required String eventId}) async {
    await FirebaseFunctions.instance
        .httpsCallable('stopLiveStreaming')
        .call({'streamId': streamId, 'eventId': eventId});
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
