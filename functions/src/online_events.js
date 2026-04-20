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
 * Join online event: Add user to event attendees with proper validation
 * Validates ticket ownership for paid events, enforces 100 limit for free events
 * Called from: browse_event_page.dart _onAttendOnline()
 */
const joinOnlineEvent = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {eventId} = req.data;
      const userId = req.auth.uid;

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

        // Check if event is online
        if (!eventData.is_online) {
          throw new HttpsError("failed-precondition", "This is not an online event");
        }

        // Check if user is already an attendee
        const isAlreadyAttendee = eventData.recent_attendees?.some(a => a.id === userId);
        if (isAlreadyAttendee) {
          return {success: true, message: "Already joined"};
        }

        // PAID EVENT: Verify user has a valid ticket
        if (eventData.pay_type !== "Free") {
          const ticketSnap = await db
              .collectionGroup("tickets")
              .where("event.id", "==", eventId)
              .where("user_id", "==", userId)
              .limit(1)
              .get();

          if (ticketSnap.empty) {
            throw new HttpsError("permission-denied", "You do not have a ticket for this event");
          }
        }

        // FREE EVENT: Check 100 attendee limit
        if (eventData.pay_type === "Free" && eventData.attendee_count >= 100) {
          throw new HttpsError("resource-exhausted", "This event has reached its 100 attendee limit");
        }

        // Get attendee info from user doc
        const userDoc = await db.collection("users").doc(userId).get();
        if (!userDoc.exists) {
          throw new HttpsError("not-found", "User not found");
        }
        const userData = userDoc.data();

        logger.info(`📋 User data retrieved for ${userId}:`, {
          avatar_url_type: typeof userData.avatar_url,
          avatar_url_value: userData.avatar_url,
          first_name_type: typeof userData.first_name,
          first_name_value: userData.first_name,
          all_fields: Object.keys(userData),
        });

        // Validate and sanitize user data (ensure they're strings, not arrays or objects)
        let avatarUrl = "";
        let firstName = "";

        if (typeof userData.avatar_url === 'string') {
          avatarUrl = userData.avatar_url;
        } else if (userData.avatar_url && typeof userData.avatar_url === 'object') {
          logger.warn(`⚠️ avatar_url is an object/array, skipping:`, userData.avatar_url);
          avatarUrl = "";
        }

        if (typeof userData.first_name === 'string') {
          firstName = userData.first_name;
        } else if (userData.first_name && typeof userData.first_name === 'object') {
          logger.warn(`⚠️ first_name is an object/array, skipping:`, userData.first_name);
          firstName = "";
        }

        logger.info(`✅ Sanitized attendee data:`, {
          id: userId,
          avatar_url: avatarUrl,
          first_name: firstName,
        });

        const attendeeObject = {
          id: userId,
          avatar_url: avatarUrl,
          first_name: firstName,
        };

        logger.info(`🔄 About to update event with:`, {
          attendeeObject: attendeeObject,
          attendeeIds: [userId],
        });

        // Add user to event attendees
        await eventDoc.ref.update({
          attendee_count: FieldValue.increment(1),
          recent_attendees: FieldValue.arrayUnion([attendeeObject]),
          attendee_ids: FieldValue.arrayUnion([userId]),
        });

        logger.info(`✨ Successfully updated event document`);

        // Add user to live stream allowed_users if stream is active
        try {
          const liveStreamSnap = await db
              .collection("events")
              .doc(eventId)
              .collection("live_streams")
              .where("status", "==", "live")
              .limit(1)
              .get();

          if (!liveStreamSnap.empty) {
            await liveStreamSnap.docs[0].ref.update({
              allowed_users: FieldValue.arrayUnion([userId]),
            });
          }
        } catch (e) {
          logger.warn(`Failed to update live stream allowed_users: ${e.message}`);
        }

        logger.info(`User ${userId} joined online event ${eventId}`);
        return {success: true, message: "Successfully joined event"};
      } catch (err) {
        logger.error(`❌ Error joining online event:`, {
          message: err.message,
          code: err.code,
          stack: err.stack,
          toString: err.toString(),
        });
        if (err instanceof HttpsError) throw err;
        throw new HttpsError("internal", "Failed to join event");
      }
    }),
);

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
  joinOnlineEvent,
  notifyAttendeeJoined,
  notifyLiveStreamStarted,
  sendGoLiveReminder,
  sendEventStartingSoon,
};
