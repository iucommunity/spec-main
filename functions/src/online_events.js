const {onCall, HttpsError} = require("firebase-functions/https");
const {onSchedule} = require("firebase-functions/scheduler");
const {withAuth} = require("./common/middleware");
const z = require("zod");
const {
  InvalidArgumentError,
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
 * Scheduled function: Send go-live reminders to organizers
 * Runs every 10 minutes, checks for events starting within next 2 hours
 * Prevents duplicate reminders by tracking sent status
 */
const sendGoLiveReminder = onSchedule(
    "every 10 minutes",
    async () => {
      try {
        const now = new Date();
        const twoHoursLater = new Date(now.getTime() + 2 * 60 * 60 * 1000);

        const upcomingEvents = await db.collection("events")
            .where("is_online", "==", true)
            .where("start", ">", Math.floor(now.getTime() / 1000))
            .where("start", "<=", Math.floor(twoHoursLater.getTime() / 1000))
            .get();

        logger.info(`Found ${upcomingEvents.docs.length} upcoming online events within 2 hours`);

        for (const eventDoc of upcomingEvents.docs) {
          const eventData = eventDoc.data();
          const organizerId = eventData.user_id;
          const startTime = new Date(eventData.start.seconds * 1000);
          const minutesUntilStart = Math.round((startTime.getTime() - now.getTime()) / (60 * 1000));

          // Check if reminder was already sent
          const reminderSent = eventData.go_live_reminder_sent === true;
          if (reminderSent) {
            logger.info(`Go-live reminder already sent for event ${eventDoc.id}`);
            continue;
          }

          // Send FCM to organizer
          await sendFCMNotification(
              organizerId,
              "Go Live Reminder",
              `Your event "${eventData.name}" starts in ${minutesUntilStart} minutes!`,
              {
                type: "go_live_reminder",
                event_id: eventDoc.id,
                event_name: eventData.name,
                minutes_until_start: minutesUntilStart,
              },
          );

          // Mark that reminder was sent
          await eventDoc.ref.update({
            go_live_reminder_sent: true,
            go_live_reminder_sent_at: FieldValue.serverTimestamp(),
          });

          logger.info(`Go-live reminder sent for event ${eventDoc.id} (${minutesUntilStart} minutes until start)`);
        }
      } catch (err) {
        logger.error("Error in sendGoLiveReminder:", err);
      }
    },
);

/**
 * Scheduled function: Send "event starting soon" notifications to attendees
 * Runs every 5 minutes, checks for events starting within next 1 hour
 * Prevents duplicate notifications by tracking sent status
 */
const sendEventStartingSoon = onSchedule(
    "every 5 minutes",
    async () => {
      try {
        const now = new Date();
        const oneHourLater = new Date(now.getTime() + 1 * 60 * 60 * 1000);

        const upcomingEvents = await db.collection("events")
            .where("is_online", "==", true)
            .where("start", ">", Math.floor(now.getTime() / 1000))
            .where("start", "<=", Math.floor(oneHourLater.getTime() / 1000))
            .get();

        logger.info(`Found ${upcomingEvents.docs.length} events starting within 1 hour`);

        for (const eventDoc of upcomingEvents.docs) {
          const eventData = eventDoc.data();
          const startTime = new Date(eventData.start.seconds * 1000);
          const minutesUntilStart = Math.round((startTime.getTime() - now.getTime()) / (60 * 1000));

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
                `${eventData.name} starts in ${minutesUntilStart} minutes!`,
                {
                  type: "event_starting_soon",
                  event_id: eventDoc.id,
                  event_name: eventData.name,
                  minutes_until_start: minutesUntilStart,
                },
            );

            // Mark that notification was sent
            await eventDoc.ref.update({
              event_starting_soon_sent: true,
              event_starting_soon_sent_at: FieldValue.serverTimestamp(),
            });

            logger.info(`Event starting soon notification sent for event ${eventDoc.id} to ${attendeeIds.length} attendees (${minutesUntilStart} minutes until start)`);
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
