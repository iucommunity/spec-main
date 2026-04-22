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
 * Join online event with server-side validation
 * Validates: ticket ownership (paid), attendee limit (free), event status, prevents duplicates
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
        console.log(`\n🚀 Starting joinOnlineEvent for user: ${userId}, event: ${eventId}`);

        // Step 0: Fetch event document
        console.log(`🔍 Step 0: Fetching event document`);
        const eventDoc = await db.collection("events").doc(eventId).get();
        if (!eventDoc.exists) {
          console.log(`❌ Step 0 FAILED: Event not found`);
          throw new HttpsError("not-found", "Event not found");
        }

        const eventData = eventDoc.data();
        console.log(`✅ Step 0 Complete: Event found`);
        console.log(`   Event fields: is_online=${eventData.is_online}, status=${eventData.status}, pay_type=${eventData.pay_type}`);
        console.log(`   attendee_count=${eventData.attendee_count}, recent_attendees count=${eventData.recent_attendees?.length || 0}`);

        // Validate: event is online
        console.log(`✔️ Validating: Event is online`);
        if (!eventData.is_online) {
          console.log(`❌ Validation FAILED: Event is not online`);
          throw new HttpsError("failed-precondition", "This is not an online event");
        }
        console.log(`✅ Validation passed`);

        // Validate: event status is 'live' (streaming)
        console.log(`✔️ Validating: Event status is 'live'`);
        if (eventData.status !== 'live') {
          console.log(`❌ Validation FAILED: Event status is '${eventData.status}', not 'live'`);
          throw new HttpsError("failed-precondition", "Event has not started yet");
        }
        console.log(`✅ Validation passed`);

        // Validate: user not already attending
        console.log(`✔️ Validating: User not already attending`);
        const isAlreadyAttendee = eventData.recent_attendees?.some(a => a.id === userId);
        if (isAlreadyAttendee) {
          console.log(`⚠️ User already in recent_attendees`);
          return {success: true, message: "Already joined"};
        }
        console.log(`✅ Validation passed: User not already attending`);


        // PAID EVENT: Verify user has a valid ticket
        if (eventData.pay_type !== "Free") {
          console.log(`💳 Validating: PAID EVENT - checking for valid ticket`);
          const ticketSnap = await db
              .collectionGroup("tickets")
              .where("event.id", "==", eventId)
              .where("user_id", "==", userId)
              .limit(1)
              .get();

          if (ticketSnap.empty) {
            console.log(`❌ Validation FAILED: No ticket found for user`);
            throw new HttpsError("permission-denied", "You do not have a ticket for this event");
          }

          // Verify ticket is valid - check if refunded
          // Note: ticket_hash check omitted for backward compatibility with existing tickets
          const ticket = ticketSnap.docs[0].data();
          console.log(`✅ Ticket found. Checking refund status...`);
          console.log(`   Ticket fields: refunded_at=${ticket.refunded_at}, is_fiat=${ticket.is_fiat}`);

          if (ticket.refunded_at != null) {
            console.log(`❌ Validation FAILED: Ticket has been refunded`);
            throw new HttpsError("permission-denied", "This ticket has been refunded");
          }
          console.log(`✅ Validation passed: Ticket is valid`);
        } else {
          console.log(`🎁 FREE EVENT - skipping ticket validation`);
        }

        // FREE EVENT: Check 100 attendee limit
        if (eventData.pay_type === "Free") {
          console.log(`✔️ Validating: FREE EVENT - checking attendee limit (current: ${eventData.attendee_count})`);
          if (eventData.attendee_count >= 100) {
            console.log(`❌ Validation FAILED: Event has reached 100 attendee limit`);
            throw new HttpsError("resource-exhausted", "This event has reached its 100 attendee limit");
          }
          console.log(`✅ Validation passed: Under 100 attendee limit`);
        }

        // Get fresh user data from database (not client-side cache)
        console.log(`📥 Step 1: Fetching user data for ${userId}`);
        const userDoc = await db.collection("users").doc(userId).get();
        if (!userDoc.exists) {
          console.log(`❌ Step 1 FAILED: User not found`);
          throw new HttpsError("not-found", "User not found");
        }
        const userData = userDoc.data();
        console.log(`✅ Step 1 Complete: User data retrieved`);
        console.log(`   Fields: ${Object.keys(userData).join(', ')}`);

        // Sanitize and validate user data - prevent XSS and data inflation attacks
        console.log(`🔍 Step 2: Sanitizing user data`);
        console.log(`   avatar_url type: ${typeof userData.avatar_url}, value: ${userData.avatar_url}`);
        console.log(`   first_name type: ${typeof userData.first_name}, value: ${userData.first_name}`);

        const avatarUrl = (userData.avatar_url || "").substring(0, 2048).trim();
        const firstName = (userData.first_name || "").substring(0, 100).trim();

        console.log(`   Sanitized avatar_url: "${avatarUrl}" (length: ${avatarUrl.length})`);
        console.log(`   Sanitized first_name: "${firstName}" (length: ${firstName.length})`);

        // Validate data is not suspicious
        if (avatarUrl.includes('<') || avatarUrl.includes('>')) {
          console.log(`❌ Step 2 FAILED: Suspicious avatar_url detected`);
          logger.warn(`Suspicious avatar_url for user ${userId}`);
          throw new HttpsError("invalid-argument", "Invalid avatar URL");
        }
        if (firstName.includes('<') || firstName.includes('>')) {
          console.log(`❌ Step 2 FAILED: Suspicious first_name detected`);
          logger.warn(`Suspicious first_name for user ${userId}`);
          throw new HttpsError("invalid-argument", "Invalid name");
        }
        console.log(`✅ Step 2 Complete: Data sanitized and validated`);

        // Create attendee object with validated, sanitized data
        console.log(`📦 Step 3: Creating attendee object`);
        const attendeeObject = {
          id: userId,
          avatar_url: avatarUrl,
          first_name: firstName,
        };
        console.log(`   attendeeObject.id type: ${typeof attendeeObject.id}, value: ${attendeeObject.id}`);
        console.log(`   attendeeObject.avatar_url type: ${typeof attendeeObject.avatar_url}, value: "${attendeeObject.avatar_url}"`);
        console.log(`   attendeeObject.first_name type: ${typeof attendeeObject.first_name}, value: "${attendeeObject.first_name}"`);
        console.log(`   Full object: ${JSON.stringify(attendeeObject)}`);
        console.log(`✅ Step 3 Complete: Attendee object created`);

        // Add user to event attendees
        console.log(`💾 Step 4: Updating event document (one field at a time)`);

        // Step 4a: Update attendee_count
        try {
          console.log(`\n   📊 Step 4a: Updating attendee_count`);
          console.log(`      Current attendee_count: ${eventData.attendee_count}`);

          const countValue = eventData.attendee_count != null ?
            FieldValue.increment(1) :
            1;

          if (eventData.attendee_count != null) {
            console.log(`      Action: Incrementing from ${eventData.attendee_count} to ${eventData.attendee_count + 1}`);
          } else {
            console.log(`      Action: Initializing to 1 (field was undefined)`);
          }

          await eventDoc.ref.update({attendee_count: countValue});
          console.log(`      ✅ Step 4a Complete: attendee_count updated`);
        } catch (countError) {
          console.log(`      ❌ Step 4a FAILED: attendee_count update error`);
          console.log(`         Error: ${countError.message}`);
          throw countError;
        }

        // Step 4b: Update recent_attendees
        try {
          console.log(`\n   👥 Step 4b: Updating recent_attendees`);
          console.log(`      Current length: ${eventData.recent_attendees?.length || 0}`);
          console.log(`      Adding: ${JSON.stringify(attendeeObject)}`);

          await eventDoc.ref.update({
            recent_attendees: FieldValue.arrayUnion([attendeeObject])
          });
          console.log(`      ✅ Step 4b Complete: recent_attendees updated`);
        } catch (attendeesError) {
          console.log(`      ❌ Step 4b FAILED: recent_attendees update error`);
          console.log(`         Error: ${attendeesError.message}`);
          console.log(`         attendeeObject type check:`);
          for (const [key, value] of Object.entries(attendeeObject)) {
            console.log(`           ${key}: ${typeof value} = ${JSON.stringify(value)}`);
          }
          throw attendeesError;
        }

        // Step 4c: Update attendee_ids
        try {
          console.log(`\n   🆔 Step 4c: Updating attendee_ids`);
          console.log(`      Current length: ${eventData.attendee_ids?.length || 0}`);
          console.log(`      Adding userId: ${userId}`);

          await eventDoc.ref.update({
            attendee_ids: FieldValue.arrayUnion([userId])
          });
          console.log(`      ✅ Step 4c Complete: attendee_ids updated`);
        } catch (idsError) {
          console.log(`      ❌ Step 4c FAILED: attendee_ids update error`);
          console.log(`         Error: ${idsError.message}`);
          throw idsError;
        }

        console.log(`\n✅ Step 4 Complete: All event document updates successful`);

        logger.info(`User ${userId} joined online event ${eventId}`);

        // Add user to live stream allowed_users if stream is active
        console.log(`📺 Step 5: Updating live stream allowed_users`);
        try {
          const liveStreamSnap = await db
              .collection("events")
              .doc(eventId)
              .collection("live_streams")
              .where("status", "==", "live")
              .limit(1)
              .get();

          if (!liveStreamSnap.empty) {
            console.log(`   Live stream found, adding user to allowed_users`);
            await liveStreamSnap.docs[0].ref.update({
              allowed_users: FieldValue.arrayUnion([userId]),
            });
            console.log(`✅ Step 5 Complete: Live stream updated`);
          } else {
            console.log(`   No active live stream found`);
            console.log(`✅ Step 5 Complete: (No live stream to update)`);
          }
        } catch (e) {
          console.log(`⚠️ Step 5 WARNING: Failed to update live stream`);
          logger.warn(`Failed to update live stream allowed_users: ${e.message}`);
        }

        // Rate limiting: Record successful join attempt to prevent spam
        // Only recorded AFTER successful join, so failed attempts don't count
        console.log(`📝 Step 6: Recording join attempt for rate limiting`);
        try {
          await db
              .collection("users")
              .doc(userId)
              .collection("join_attempts")
              .doc(eventId)
              .set({
                timestamp: admin.firestore.FieldValue.serverTimestamp(),
                event_id: eventId,
              }, {merge: true});
          console.log(`✅ Step 6 Complete: Join attempt recorded`);
        } catch (e) {
          console.log(`⚠️ Step 6 WARNING: Failed to record join attempt`);
          logger.warn(`Failed to record join attempt: ${e.message}`);
        }

        console.log(`\n🎉 SUCCESS: User ${userId} successfully joined event ${eventId}\n`);
        return {success: true, message: "Successfully joined event"};
      } catch (err) {
        logger.error(`Error joining online event:`, err);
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
