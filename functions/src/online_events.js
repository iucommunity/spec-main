const {onCall, HttpsError} = require("firebase-functions/https");
const {onSchedule} = require("firebase-functions/scheduler");
const {withAuth} = require("./common/middleware");
const z = require("zod");
const {
  InvalidArgumentError,
  UserNotFound,
  PermissionDenied,
} = require("./common/errors");
const {db, admin} = require("./common/firebase");
const {FieldValue} = require("firebase-admin/firestore");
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

// Helper function to send FCM to multiple users
async function sendFCMNotificationToMultiple(userIds, notificationTitle, notificationBody, dataPayload) {
  try {
    const allTokens = [];
    const tokenToUserMap = {};

    for (const userId of userIds) {
      const userDoc = await db.collection("users").doc(userId).get();
      if (!userDoc.exists) {
        logger.warn(`User ${userId} not found for FCM notification`);
        continue;
      }

      const userData = userDoc.data();
      const fcmTokens = userData.fcm_tokens || [];

      for (const token of fcmTokens) {
        allTokens.push(token);
        tokenToUserMap[token] = userId;
      }
    }

    if (allTokens.length === 0) {
      logger.info(`No FCM tokens available for notification`);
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
      tokens: allTokens,
    });

    logger.info(`FCM multicast sent: ${response.successCount} sent, ${response.failureCount} failed`);
  } catch (err) {
    logger.error(`Failed to send FCM multicast notification:`, err);
  }
}

/**
 * Notify organizer when an attendee joins an online event
 * Called from: browse_event_page.dart _onAttendOnline()
 */
const notifyAttendeeJoined = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {eventId, attendeeId, attendeeName} = req.data;

      const schema = z.object({
        eventId: z.string().nonempty(),
        attendeeId: z.string().nonempty(),
        attendeeName: z.string().nonempty(),
      });

      try {
        schema.parse(req.data);
      } catch (e) {
        throw new InvalidArgumentError();
      }

      try {
        const eventDoc = await db.collection("events").doc(eventId).get();
        if (!eventDoc.exists) {
          throw new HttpsError("not-found", "Event not found");
        }

        const eventData = eventDoc.data();
        const organizerId = eventData.user_id;

        // Send FCM to organizer
        await sendFCMNotification(
            organizerId,
            "Attendee Joined",
            `${attendeeName} joined your online event`,
            {
              type: "attendee_joined",
              event_id: eventId,
              event_name: eventData.name,
              attendee_id: attendeeId,
              attendee_name: attendeeName,
            },
        );

        logger.info(`Attendee joined notification sent to organizer ${organizerId}`);
      } catch (err) {
        logger.error(`Failed to send attendee joined notification:`, err);
        if (err instanceof HttpsError) throw err;
        throw new HttpsError("internal", "Failed to send notification");
      }
    }),
);

/**
 * Notify all attendees when organizer starts live streaming
 * Called from: live_video_record.dart onVideoStreamingButtonPressed()
 */
const notifyLiveStreamStarted = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {eventId} = req.data;

      const schema = z.object({
        eventId: z.string().nonempty(),
      });

      try {
        schema.parse(req.data);
      } catch (e) {
        throw new InvalidArgumentError();
      }

      try {
        const eventDoc = await db.collection("events").doc(eventId).get();
        if (!eventDoc.exists) {
          throw new HttpsError("not-found", "Event not found");
        }

        const eventData = eventDoc.data();

        // Get all attendee IDs from recent_attendees
        const attendeeIds = eventData.recent_attendees?.map(a => a.id) || [];

        if (attendeeIds.length === 0) {
          logger.info(`No attendees to notify for event ${eventId}`);
          return {success: true, notifiedCount: 0};
        }

        // Filter out organizer from attendees list
        const attendeesToNotify = attendeeIds.filter(id => id !== req.auth.uid);

        // Send FCM to all attendees
        await sendFCMNotificationToMultiple(
            attendeesToNotify,
            "Event Going Live",
            `${eventData.name} is now live!`,
            {
              type: "online_event_live_started",
              event_id: eventId,
              event_name: eventData.name,
            },
        );

        logger.info(`Live stream started notification sent to ${attendeesToNotify.length} attendees`);
        return {success: true, notifiedCount: attendeesToNotify.length};
      } catch (err) {
        logger.error(`Failed to send live stream started notification:`, err);
        if (err instanceof HttpsError) throw err;
        throw new HttpsError("internal", "Failed to send notification");
      }
    }),
);

/**
 * Scheduled function: Send go-live reminders to organizers 15 minutes before event start
 * Runs every hour, checks for events starting in next 20 minutes (to handle timing variance)
 */
const sendGoLiveReminder = onSchedule(
    "every hour",
    async (context) => {
      try {
        const now = new Date();
        const fifteenMinutesLater = new Date(now.getTime() + 15 * 60 * 1000);
        const twentyMinutesLater = new Date(now.getTime() + 20 * 60 * 1000);

        const upcomingEvents = await db.collection("events")
            .where("is_online", "==", true)
            .where("start", ">=", Math.floor(fifteenMinutesLater.getTime() / 1000))
            .where("start", "<=", Math.floor(twentyMinutesLater.getTime() / 1000))
            .get();

        logger.info(`Found ${upcomingEvents.docs.length} upcoming online events`);

        for (const eventDoc of upcomingEvents.docs) {
          const eventData = eventDoc.data();
          const organizerId = eventData.user_id;

          // Check if reminder was already sent (optional - prevents duplicate reminders)
          const reminderSent = eventData.go_live_reminder_sent === true;
          if (reminderSent) {
            logger.info(`Go-live reminder already sent for event ${eventDoc.id}`);
            continue;
          }

          // Send FCM to organizer
          await sendFCMNotification(
              organizerId,
              "Go Live Reminder",
              `Your event "${eventData.name}" starts in 15 minutes!`,
              {
                type: "go_live_reminder",
                event_id: eventDoc.id,
                event_name: eventData.name,
              },
          );

          // Mark that reminder was sent
          await eventDoc.ref.update({
            go_live_reminder_sent: true,
            go_live_reminder_sent_at: FieldValue.serverTimestamp(),
          });

          logger.info(`Go-live reminder sent for event ${eventDoc.id}`);
        }
      } catch (err) {
        logger.error("Error in sendGoLiveReminder:", err);
      }
    },
);

/**
 * Scheduled function: Send "event starting soon" notifications to attendees 5 minutes before event start
 * Runs every 5 minutes, checks for events starting in next 10 minutes
 */
const sendEventStartingSoon = onSchedule(
    "every 5 minutes",
    async (context) => {
      try {
        const now = new Date();
        const fiveMinutesLater = new Date(now.getTime() + 5 * 60 * 1000);
        const tenMinutesLater = new Date(now.getTime() + 10 * 60 * 1000);

        const upcomingEvents = await db.collection("events")
            .where("is_online", "==", true)
            .where("start", ">=", Math.floor(fiveMinutesLater.getTime() / 1000))
            .where("start", "<=", Math.floor(tenMinutesLater.getTime() / 1000))
            .get();

        logger.info(`Found ${upcomingEvents.docs.length} events starting soon`);

        for (const eventDoc of upcomingEvents.docs) {
          const eventData = eventDoc.data();

          // Check if notification was already sent
          const notificationSent = eventData.event_starting_soon_sent === true;
          if (notificationSent) {
            logger.info(`Event starting soon notification already sent for event ${eventDoc.id}`);
            continue;
          }

          // Get all attendee IDs
          const attendeeIds = eventData.recent_attendees?.map(a => a.id) || [];

          if (attendeeIds.length > 0) {
            // Send FCM to all attendees
            await sendFCMNotificationToMultiple(
                attendeeIds,
                "Event Starting Soon",
                `${eventData.name} starts in 5 minutes!`,
                {
                  type: "event_starting_soon",
                  event_id: eventDoc.id,
                  event_name: eventData.name,
                },
            );

            // Mark that notification was sent
            await eventDoc.ref.update({
              event_starting_soon_sent: true,
              event_starting_soon_sent_at: FieldValue.serverTimestamp(),
            });

            logger.info(`Event starting soon notification sent for event ${eventDoc.id} to ${attendeeIds.length} attendees`);
          }
        }
      } catch (err) {
        logger.error("Error in sendEventStartingSoon:", err);
      }
    },
);

module.exports = {
  notifyAttendeeJoined,
  notifyLiveStreamStarted,
  sendGoLiveReminder,
  sendEventStartingSoon,
};
