const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const z = require("zod");
const {
  InvalidArgumentError,
  UserNotFound,
  PermissionDenied,
  EventNotFound,
} = require("./common/errors");
const {db, admin} = require("./common/firebase");
const {Mux} = require("@mux/mux-node");
const {FieldValue} = require("firebase-admin/firestore");
const {getStorage} = require("firebase-admin/storage");
const {logger} = require("firebase-functions");

// Helper function to send FCM push notification
async function sendFCMNotification(userId, notificationTitle, notificationBody, dataPayload) {
  try {
    const userDoc = await db.collection("users").doc(userId).get();
    if (!userDoc.exists) {
      logger.warn(`User ${userId} not found for FCM notification`);
      return;
    }

    const userData = userDoc.data();
    const fcmTokens = userData.fcm_tokens || [];

    if (fcmTokens.length === 0) {
      logger.info(`No FCM tokens for user ${userId}`);
      return;
    }

    // FCM data payload values MUST be strings
    const stringData = {};
    for (const [key, value] of Object.entries(dataPayload || {})) {
      stringData[key] = String(value);
    }

    const message = {
      notification: {
        title: notificationTitle,
        body: notificationBody,
      },
      data: stringData,
      android: {
        priority: "high",
        ttl: 3600,
      },
      apns: {
        headers: {
          "apns-priority": "10",
        },
      },
    };

    const response = await admin.messaging().sendMulticast({
      ...message,
      tokens: fcmTokens,
    });

    logger.info(`FCM sent to ${userId}: ${response.successCount} sent, ${response.failureCount} failed`);
  } catch (err) {
    logger.error(`Failed to send FCM notification to ${userId}:`, err);
  }
}

// ✅ Upload video (promotional or feed content)
const uploadVideo = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {
        eventId,
        description,
        allowComments,
        allowedUsers,
        whoCanSee,
        type,
      } = req.data;
      const schema = z.object({
        eventId: z.string().optional(),
        description: z.string().nonempty(),
        allowComments: z.boolean(),
        allowedUsers: z.array(z.string().nonempty()),
        whoCanSee: z.enum(["everyone", "private", "followers"]),
        type: z.enum(["promotional", "feed"]),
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
      } catch (muxError) {
        console.error("Mux API error:", muxError);
        throw new HttpsError(
            "unavailable",
            "Failed to initialize video streaming. Please try again.",
        );
      }

      let organizerId = null;
      let submitterFirstName = null;
      let submitterLastName = null;
      let eventName = null;
      let sendFcmNotification = false;

      await db.runTransaction(async (transaction) => {
        const userDoc = db.collection("users").doc(req.auth.uid);
        const userData = await transaction.get(userDoc);
        if (!userData.exists) throw new UserNotFound();

        submitterFirstName = userData.data().first_name;
        submitterLastName = userData.data().last_name;

        // Determine publish_status and ensure organizer can see event videos
        let publishStatus = "approved";
        const finalAllowedUsers = [...allowedUsers];
        let eventData = null;
        if (eventId) {
          const eventDoc = await transaction.get(db.collection("events").doc(eventId));
          if (eventDoc.exists) {
            eventData = eventDoc.data();
            organizerId = eventData.user_id;
            if (organizerId !== req.auth.uid) {
            // Attendee must own a ticket for this event
              const ticketSnap = await db
                  .collection("users")
                  .doc(req.auth.uid)
                  .collection("tickets")
                  .where("event.id", "==", eventId)
                  .limit(1)
                  .get();
              if (ticketSnap.empty) {
                throw new PermissionDenied("You must have a ticket to submit a video for this event");
              }
              // Attendee video: requires organizer approval
              publishStatus = "pending_approval";
            }
            // Add organizer to allowed_users so they can always query event videos
            if (!finalAllowedUsers.includes(organizerId)) {
              finalAllowedUsers.push(organizerId);
            }
          }
        }

        const data = {
          event_id: eventId ?? "",
          user: {
            id: req.auth.uid,
            first_name: userData.data().first_name,
            last_name: userData.data().last_name,
            avatar_url: userData.data().avatar_url,
          },
          created_at: FieldValue.serverTimestamp(),
          type: type,
          description,
          total_comments: 0,
          total_likes: 0,
          score: 0.0,
          allow_comments: allowComments,
          allowed_users: finalAllowedUsers,
          who_can_see: whoCanSee,
          publish_status: publishStatus,
        };
        transaction.create(videoDoc, data);

        // Notify organizer when attendee submits a video
        if (publishStatus === "pending_approval" && organizerId) {
          const notifRef = db
              .collection("users")
              .doc(organizerId)
              .collection("notifications")
              .doc(`video_submission_${videoDoc.id}`);
          transaction.create(notifRef, {
            created_at: FieldValue.serverTimestamp(),
            read: false,
            type: "video_submission",
            message: `'${userData.data().first_name} ${userData.data().last_name}' submitted a video for '${eventData.name}'`,
            data: {
              video_id: videoDoc.id,
              event_id: eventId,
              event_name: eventData.name,
              submitter_id: req.auth.uid,
              submitter_first_name: userData.data().first_name,
              submitter_last_name: userData.data().last_name,
              submitter_avatar_url: userData.data().avatar_url,
            },
          });
          eventName = eventData.name;
          sendFcmNotification = true;
        }
      });

      // Send FCM after transaction completes
      if (sendFcmNotification && organizerId) {
        await sendFCMNotification(
            organizerId,
            "Video Submitted",
            `'${submitterFirstName} ${submitterLastName}' submitted a video`,
            {
              type: "video_submission",
              event_id: eventId,
              event_name: eventName,
            },
        );
      }

      return {
        uploadUrl: result.url,
        docId: videoDoc.id,
      };
    }),
);

// ✅ Create live stream (real-time event broadcast)
const createLiveStream = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {
        eventId,
        description,
        allowComments,
        allowedUsers,
        whoCanSee,
      } = req.data;
      const schema = z.object({
        eventId: z.string().nonempty(),
        description: z.string().nonempty(),
        allowComments: z.boolean(),
        allowedUsers: z.array(z.string().nonempty()),
        whoCanSee: z.enum(["everyone", "private", "followers"]),
      });
      try {
        schema.parse(req.data);
      } catch (e) {
        throw new InvalidArgumentError();
      }

      // Verify organizer permission
      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) throw new EventNotFound();

      const eventData = eventDoc.data();
      if (eventData.user_id !== req.auth.uid) {
        throw new PermissionDenied("Only the event organizer can create a live stream");
      }

      if (!eventData.is_online) {
        throw new HttpsError("failed-precondition", "Live streaming is only available for online events");
      }

      if (!process.env.MUX_TOKEN_ID || !process.env.MUX_TOKEN_SECRET) {
        throw new HttpsError("failed-precondition", "Video streaming service is not configured");
      }

      const muxClient = new Mux({
        tokenId: process.env.MUX_TOKEN_ID,
        tokenSecret: process.env.MUX_TOKEN_SECRET,
      });

      let result;
      try {
        const liveStreamConfig = {
          playback_policy: ["public"],
          new_asset_settings: {
            playback_policy: ["public"],
            meta: {
              title: "live",
              creator_id: req.auth.uid,
              event_id: eventId,
            },
          },
          passthrough: whoCanSee,
        };

        result = await muxClient.video.liveStreams.create(liveStreamConfig);
        console.log("✅ Mux liveStreams.create SUCCESS");
        console.log("📦 Mux Response Keys:", Object.keys(result));
        console.log("🔑 stream_key:", result.stream_key);
      } catch (muxError) {
        console.error("Mux API error:", muxError);
        throw new HttpsError(
            "unavailable",
            "Failed to initialize live streaming. Please try again.",
        );
      }

      // Initialize organizer in allowed users
      const finalAllowedUsers = [...allowedUsers];
      if (!finalAllowedUsers.includes(req.auth.uid)) {
        finalAllowedUsers.push(req.auth.uid);
      }

      // Add current attendees for online events
      if (eventData.recent_attendees) {
        for (const attendee of eventData.recent_attendees) {
          if (!finalAllowedUsers.includes(attendee.id)) {
            finalAllowedUsers.push(attendee.id);
          }
        }
      }

      const streamDoc = db.collection("events").doc(eventId).collection("live_streams").doc();

      await db.runTransaction(async (transaction) => {
        const userDoc = await transaction.get(db.collection("users").doc(req.auth.uid));
        if (!userDoc.exists) throw new UserNotFound();

        // For private events, add users with accepted invitations (inside transaction for atomicity)
        if (eventData.visibility === 'private') {
          const invitationsSnap = await db
              .collection('events')
              .doc(eventId)
              .collection('invitations')
              .where('attending_status', '==', 'Attending')
              .get();

          for (const invDoc of invitationsSnap.docs) {
            const invData = invDoc.data();
            const contactId = invData.contact_id;
            if (!finalAllowedUsers.includes(contactId)) {
              finalAllowedUsers.push(contactId);
            }
          }
        }

        const streamData = {
          id: streamDoc.id,
          event_id: eventId,
          organizer_id: req.auth.uid,
          status: "live",
          playback_id: result.playback_ids[0].id,
          livePlaybackId: result.playback_ids[0].id,
          live_stream_id: result.id,
          allowed_users: finalAllowedUsers,
          created_at: FieldValue.serverTimestamp(),
          ended_at: null,
          description: description,
          allow_comments: allowComments,
          who_can_see: whoCanSee,
        };

        transaction.create(streamDoc, streamData);

        // Update event status to 'live'
        transaction.update(db.collection("events").doc(eventId), {
          status: "live",
        });
      });

      const streamKey = result.stream_key || result.data?.stream_key;
      const srtPassphrase = result.srt_passphrase || result.data?.srt_passphrase;

      if (!streamKey) {
        console.error("❌ Missing stream_key in Mux response!");
        throw new HttpsError("internal", "Failed to get streaming credentials from Mux");
      }

      return {
        stream_key: streamKey,
        docId: streamDoc.id,
        srt_passphrase: srtPassphrase || null,
      };
    }),
);

const stopLiveStreaming = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {streamId, eventId} = req.data;
      const muxClient = new Mux({
        tokenId: process.env.MUX_TOKEN_ID,
        tokenSecret: process.env.MUX_TOKEN_SECRET,
        webhookSecret: process.env.MUX_WEBHOOK_SECRET,
      });

      if (!eventId) throw new HttpsError("invalid-argument", "eventId is required");

      const streamDoc = await db.collection("events").doc(eventId).collection("live_streams").doc(streamId).get();
      if (!streamDoc.exists) throw new HttpsError("not-found");

      const streamData = streamDoc.data();
      if (streamData.organizer_id !== req.auth.uid) throw new PermissionDenied();

      // Stop the Mux live stream
      await muxClient.video.liveStreams.complete(streamData.live_stream_id);

      // Update event status and end time
      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) throw new EventNotFound();

      const eventData = eventDoc.data();

      await db.runTransaction(async (transaction) => {
        // Update live stream status
        transaction.update(streamDoc.ref, {
          status: "finished",
          ended_at: FieldValue.serverTimestamp(),
        });

        // Update event to finished status
        transaction.update(db.collection("events").doc(eventId), {
          status: "finished",
          end: FieldValue.serverTimestamp(),
        });
      });

      // Collect all attendees who joined the event
      const attendeeIds = eventData.recent_attendees?.map((a) => a.id) || [];

      // Send notifications to all attendees
      const batch = db.batch();
      for (const attendeeId of attendeeIds) {
        const notifRef = db
            .collection("users")
            .doc(attendeeId)
            .collection("notifications")
            .doc(`event_finished_${eventId}`);
        batch.set(notifRef, {
          created_at: FieldValue.serverTimestamp(),
          read: false,
          type: "event_finished",
          message: `The event '${eventData.name}' has ended.`,
          data: {
            event_id: eventId,
            event_name: eventData.name,
          },
        });

        // Create review rating notification (same as offline events)
        const reviewRef = db
            .collection("users")
            .doc(attendeeId)
            .collection("notifications")
            .doc(`event_review_${eventId}_${attendeeId}`);
        batch.set(reviewRef, {
          created_at: FieldValue.serverTimestamp(),
          read: false,
          type: "event_review",
          message: `How was '${eventData.name}'? Leave a review!`,
          data: {
            event_id: eventId,
            event_name: eventData.name,
            organizer_id: eventData.user_id,
          },
        });
      }
      await batch.commit();

      // Send FCM notifications to attendees
      for (const attendeeId of attendeeIds) {
        await sendFCMNotification(
            attendeeId,
            "Event Ended",
            `The event '${eventData.name}' has ended.`,
            {
              type: "event_finished",
              event_id: eventId,
              event_name: eventData.name,
            },
        );
      }
    }),
);

const addComment = onCall(
    {/* enforceAppCheck: true */},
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
    {/* enforceAppCheck: true */},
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
const deleteVideo = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {videoId} = req.data;
      if (!videoId) throw new InvalidArgumentError();

      const videoDoc = await db.collection("videos").doc(videoId).get();
      if (!videoDoc.exists) throw new HttpsError("not-found", "Video not found");

      const video = videoDoc.data();

      // Only the video owner OR the event organizer can delete
      let authorized = video.user.id === req.auth.uid;
      if (!authorized && video.event_id) {
        const eventDoc = await db.collection("events").doc(video.event_id).get();
        if (eventDoc.exists && eventDoc.data().user_id === req.auth.uid) {
          authorized = true;
        }
      }
      if (!authorized) throw new PermissionDenied();

      // Delete Mux asset
      if (video.asset_id) {
        try {
          const muxClient = new Mux({
            tokenId: process.env.MUX_TOKEN_ID,
            tokenSecret: process.env.MUX_TOKEN_SECRET,
          });
          await muxClient.video.assets.delete(video.asset_id);
        } catch (e) {
          console.error("Failed to delete Mux asset:", e);
        }
      }

      // Delete Mux live stream if applicable
      if (video.live_stream_id) {
        try {
          const muxClient = new Mux({
            tokenId: process.env.MUX_TOKEN_ID,
            tokenSecret: process.env.MUX_TOKEN_SECRET,
          });
          await muxClient.video.liveStreams.delete(video.live_stream_id);
        } catch (e) {
          console.error("Failed to delete Mux live stream:", e);
        }
      }

      // Delete thumbnail from Storage
      try {
        const file = getStorage().bucket().file("videos/" + videoId + ".png");
        await file.delete();
      } catch (e) {
        console.error("Failed to delete thumbnail:", e);
      }

      // Delete subcollections (comments, likes)
      const batch = db.batch();
      const comments = await videoDoc.ref.collection("comments").get();
      comments.docs.forEach((doc) => batch.delete(doc.ref));
      const likes = await videoDoc.ref.collection("likes").get();
      likes.docs.forEach((doc) => batch.delete(doc.ref));
      batch.delete(videoDoc.ref);
      await batch.commit();

      // Clean up feed references
      const feedDocs = await db.collectionGroup("feeds")
          .where("id", "==", videoId).get();
      if (!feedDocs.empty) {
        const feedBatch = db.batch();
        feedDocs.docs.forEach((doc) => feedBatch.delete(doc.ref));
        await feedBatch.commit();
      }
    }),
);

const approveVideo = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {videoId} = req.data;
      if (!videoId) throw new InvalidArgumentError();

      const videoDoc = await db.collection("videos").doc(videoId).get();
      if (!videoDoc.exists) throw new HttpsError("not-found", "Video not found");

      const video = videoDoc.data();
      if (!video.event_id) throw new PermissionDenied();

      // Only event organizer can approve
      const eventDoc = await db.collection("events").doc(video.event_id).get();
      if (!eventDoc.exists || eventDoc.data().user_id !== req.auth.uid) {
        throw new PermissionDenied();
      }

      await videoDoc.ref.update({publish_status: "approved"});

      // Notify the attendee that their video was approved
      const submitterId = video.user.id;
      const eventName = eventDoc.data().name;
      const organizerId = req.auth.uid;
      await db
          .collection("users")
          .doc(submitterId)
          .collection("notifications")
          .doc(`video_approved_${videoId}`)
          .set({
            created_at: FieldValue.serverTimestamp(),
            read: false,
            type: "video_approved",
            message: `Your video for '${eventName}' has been approved`,
            data: {
              video_id: videoId,
              event_id: video.event_id,
              event_name: eventName,
              organizer_id: organizerId,
            },
          });

      // Send FCM push notification
      await sendFCMNotification(
          submitterId,
          "Video Approved",
          `Your video for '${eventName}' has been approved`,
          {
            type: "video_approved",
            video_id: videoId,
            event_id: video.event_id,
            event_name: eventName,
          },
      );
    }),
);

const rejectVideo = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {videoId} = req.data;
      if (!videoId) throw new InvalidArgumentError();

      const videoDoc = await db.collection("videos").doc(videoId).get();
      if (!videoDoc.exists) throw new HttpsError("not-found", "Video not found");

      const video = videoDoc.data();
      if (!video.event_id) throw new PermissionDenied();

      // Only event organizer can reject
      const eventDoc = await db.collection("events").doc(video.event_id).get();
      if (!eventDoc.exists || eventDoc.data().user_id !== req.auth.uid) {
        throw new PermissionDenied();
      }

      // Notify the attendee that their video was declined
      const submitterId = video.user.id;
      const eventName = eventDoc.data().name;
      const organizerId = req.auth.uid;
      await db
          .collection("users")
          .doc(submitterId)
          .collection("notifications")
          .doc(`video_declined_${videoId}`)
          .set({
            created_at: FieldValue.serverTimestamp(),
            read: false,
            type: "video_declined",
            message: `Your video for '${eventName}' has been declined`,
            data: {
              video_id: videoId,
              event_id: video.event_id,
              event_name: eventName,
              organizer_id: organizerId,
            },
          });

      // Send FCM push notification
      await sendFCMNotification(
          submitterId,
          "Video Declined",
          `Your video for '${eventName}' has been declined`,
          {
            type: "video_declined",
            video_id: videoId,
            event_id: video.event_id,
            event_name: eventName,
          },
      );

      // Fully delete the video (Mux + Storage + Firestore)
      if (video.asset_id) {
        try {
          const muxClient = new Mux({
            tokenId: process.env.MUX_TOKEN_ID,
            tokenSecret: process.env.MUX_TOKEN_SECRET,
          });
          await muxClient.video.assets.delete(video.asset_id);
        } catch (e) {
          console.error("Failed to delete Mux asset:", e);
        }
      }
      if (video.live_stream_id) {
        try {
          const muxClient = new Mux({
            tokenId: process.env.MUX_TOKEN_ID,
            tokenSecret: process.env.MUX_TOKEN_SECRET,
          });
          await muxClient.video.liveStreams.delete(video.live_stream_id);
        } catch (e) {
          console.error("Failed to delete Mux live stream:", e);
        }
      }
      try {
        const file = getStorage().bucket().file("videos/" + videoId + ".png");
        await file.delete();
      } catch (e) {
        console.error("Failed to delete thumbnail:", e);
      }
      const batch = db.batch();
      const comments = await videoDoc.ref.collection("comments").get();
      comments.docs.forEach((doc) => batch.delete(doc.ref));
      const likes = await videoDoc.ref.collection("likes").get();
      likes.docs.forEach((doc) => batch.delete(doc.ref));
      batch.delete(videoDoc.ref);
      await batch.commit();

      const feedDocs = await db.collectionGroup("feeds")
          .where("id", "==", videoId).get();
      if (!feedDocs.empty) {
        const feedBatch = db.batch();
        feedDocs.docs.forEach((doc) => feedBatch.delete(doc.ref));
        await feedBatch.commit();
      }
    }),
);

module.exports = {
  uploadVideo,
  createLiveStream,
  stopLiveStreaming,
  addComment,
  likeVideo,
  deleteVideo,
  approveVideo,
  rejectVideo,
};
