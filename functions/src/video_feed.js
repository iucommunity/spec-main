const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const z = require("zod");
const {
  InvalidArgumentError,
  UserNotFound,
  PermissionDenied,
} = require("./common/errors");
const {db} = require("./common/firebase");
const {Mux} = require("@mux/mux-node");
const {FieldValue} = require("firebase-admin/firestore");

const createVideo = onCall(
    withAuth(async (req) => {
      const {
        eventId,
        description,
        allowComments,
        allowedUsers,
        whoCanSee,
        isLive,
      } = req.data;
      const schema = z.object({
        eventId: z.string(),
        description: z.string().nonempty(),
        allowComments: z.boolean(),
        allowedUsers: z.array(z.string().nonempty()),
        whoCanSee: z.enum(["everyone", "private", "followers"]),
        isLive: z.boolean(),
      });
      try {
        schema.parse(req.data);
      } catch (e) {
        throw new InvalidArgumentError();
      }

      const videoDoc = db.collection("videos").doc();

      if (!process.env.MUX_TOKEN_ID || !process.env.MUX_TOKEN_SECRET) {
        throw new HttpsError("failed-precondition", "Video streaming service is not configured");
      }

      const muxClient = new Mux({
        tokenId: process.env.MUX_TOKEN_ID,
        tokenSecret: process.env.MUX_TOKEN_SECRET,
      });
      let result;
      try {
        if (isLive) {
          result = await muxClient.video.liveStreams.create({
            playback_policy: ["public"],
            latency_mode: "low",
            reconnect_window: 60,
            reconnect_slate_url:
            "https://firebasestorage.googleapis.com/v0/b/endless-matter-433118-b3.appspot.com/o/system%2Fslate.png?alt=media&token=c9eb2899-0460-46cf-9461-a30e6330b4e5",
            new_asset_settings: {
              playback_policy: ["public"],
              meta: {
                title: "live",
                creator_id: req.auth.uid,
                external_id: videoDoc.id,
              },
            },
            passthrough: whoCanSee,
          });
        } else {
          result = await muxClient.video.uploads.create({
            new_asset_settings: {
              playback_policy: ["public"],
              meta: {
                title: "ondemand",
                creator_id: req.auth.uid,
                external_id: videoDoc.id,
              },
              passthrough: whoCanSee,
            },
            cors_origin: "*",
            timeout: 3600,
          });
        }
      } catch (muxError) {
        console.error("Mux API error:", muxError);
        throw new HttpsError(
          "unavailable",
          "Failed to initialize video streaming. Please try again.",
        );
      }
      await db.runTransaction(async (transaction) => {
        const userDoc = db.collection("users").doc(req.auth.uid);
        const userData = await transaction.get(userDoc);
        if (!userData.exists) throw new UserNotFound();
        const data = {
          event_id: eventId,
          user: {
            id: req.auth.uid,
            first_name: userData.data().first_name,
            last_name: userData.data().last_name,
            avatar_url: userData.data().avatar_url,
          },
          created_at: FieldValue.serverTimestamp(),
          is_live: isLive,
          description,
          total_comments: 0,
          total_likes: 0,
          score: 0.0,
          allow_comments: allowComments,
          allowed_users: allowedUsers,
          who_can_see: whoCanSee,
          video_status: isLive ? "idle" : "pending",
        };
        if (isLive) {
          data["live_playback_id"] = result.playback_ids[0].id;
          data["live_stream_id"] = result.id;
        }
        transaction.create(videoDoc, data);
      });
      if (isLive) {
        return {
          stream_key: result.stream_key,
          docId: videoDoc.id,
          srt_passphrase: result.srt_passphrase,
        };
      } else {
        return {
          uploadUrl: result.url,
          docId: videoDoc.id,
        };
      }
    }),
);

const stopLiveStreaming = onCall(
    withAuth(async (req) => {
      const {videoId} = req.data;
      const muxClient = new Mux({
        tokenId: process.env.MUX_TOKEN_ID,
        tokenSecret: process.env.MUX_TOKEN_SECRET,
        webhookSecret: process.env.MUX_WEBHOOK_SECRET,
      });
      const videoDoc = await db.collection("videos").doc(videoId).get();
      if (!videoDoc.exists) throw new HttpsError("not-found");
      if (videoDoc.data().user.id != req.auth.uid) throw new PermissionDenied();
      await muxClient.video.liveStreams.complete(videoDoc.data().live_stream_id);
    }),
);

const addComment = onCall(
    withAuth(async (request) => {
      const schema = z.object({
        comment: z.string().nonempty(),
      });
      try {
        schema.parse(request.data);
      } catch (e) {
        console.log(e);
        throw new InvalidArgumentError();
      }

      const {videoId, comment} = request.data;
      const [videoDoc, userDoc] = await db.getAll(
          db.collection("videos").doc(videoId),
          db.collection("users").doc(request.auth.uid),
      );
      if (!videoDoc.exists || !userDoc.exists) throw new HttpsError("not-found");
      const video = videoDoc.data();
      const user = userDoc.data();
      if (!video.allow_comments) throw new PermissionDenied();
      if (
        video.who_can_see == "everyone" ||
      video.user_id == request.auth.uid ||
      video.allowed_users.includes(request.auth.uid)
      ) {
        const batch = db.batch();
        batch.set(videoDoc.ref.collection("comments").doc(), {
          user: {
            id: request.auth.uid,
            first_name: user.first_name,
            last_name: user.last_name,
            avatar_url: user.avatar_url,
          },
          comment,
          created_at: FieldValue.serverTimestamp(),
        });
        batch.update(videoDoc.ref, {
          total_comments: FieldValue.increment(1),
          score: FieldValue.increment(0.3),
        });
        await batch.commit();
      } else throw new PermissionDenied();
    }),
);

const likeVideo = onCall(
    withAuth(async (request) => {
      const {videoId} = request.data;
      const [videoDoc, likeDoc] = await db.getAll(
          db.collection("videos").doc(videoId),
          db
              .collection("videos")
              .doc(videoId)
              .collection("likes")
              .doc(request.auth.uid),
      );
      if (!videoDoc.exists) throw new HttpsError("not-found");
      const video = videoDoc.data();
      if (video.user.id == request.auth.uid) throw new PermissionDenied();
      if (
        video.who_can_see == "everyone" ||
      video.user_id == request.auth.uid ||
      video.allowed_users.includes(request.auth.uid)
      ) {
        const batch = db.batch();
        if (likeDoc.exists) {
          batch.delete(videoDoc.ref.collection("likes").doc(request.auth.uid));
        } else {
          batch.set(videoDoc.ref.collection("likes").doc(request.auth.uid), {});
        }
        batch.update(videoDoc.ref, {
          total_likes: FieldValue.increment(likeDoc.exists ? -1 : 1),
          score: FieldValue.increment(likeDoc.exists ? -0.7 : 0.7),
        });
        await batch.commit();
      } else throw new PermissionDenied();
    }),
);
module.exports = {
  createVideo,
  stopLiveStreaming,
  addComment,
  likeVideo,
};
