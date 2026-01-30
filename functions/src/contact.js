const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {admin} = require("./common/firebase");

const sendContactRequest = onCall(
    withAuth(async (request) => {
      const {contact_id} = request.data;

      if (!contact_id) {
        throw new HttpsError("invalid-argument", "Contact ID is required.");
      }

      const me = request.auth.uid;

      if (me === contact_id) {
        throw new HttpsError("failed-precondition", "Cannot send request to yourself.");
      }

      const db = admin.firestore();

      // Check if request already exists
      const existingRequest = await db
          .collection("contact_requests")
          .where("from_id", "==", me)
          .where("to_id", "==", contact_id)
          .limit(1)
          .get();

      if (!existingRequest.empty) {
        throw new HttpsError("already-exists", "Contact request already sent.");
      }
      const fromUserRef = db.collection("users").doc(me);
      const toUserRef = db.collection("users").doc(contact_id);
      const contactRequestsRef = db.collection("contact_requests");
      const notificationsRef = db.collection("users").doc(contact_id).collection("notifications");
      console.log("before transaction");
      try {
        await db.runTransaction(async (transaction) => {
        // Get user info in transaction
          const [fromUserDoc, toUserDoc] = await Promise.all([
            transaction.get(fromUserRef),
            transaction.get(toUserRef),
          ]);

          if (!fromUserDoc.exists || !toUserDoc.exists) {
            throw new HttpsError("not-found", "User not found.");
          }

          const fromUserData = fromUserDoc.data();
          const toUserData = toUserDoc.data();

          const now = admin.firestore.FieldValue.serverTimestamp();

          // Create contact request
          transaction.set(contactRequestsRef.doc(), {
            from_id: me,
            to_id: contact_id,
            from_first_name: fromUserData?.first_name || "",
            from_last_name: fromUserData?.last_name || "",
            from_avatar_url: fromUserData?.avatar_url || "",
            to_first_name: toUserData?.first_name || "",
            to_last_name: toUserData?.last_name || "",
            to_avatar_url: toUserData?.avatar_url || "",
            created_at: now,
          });

          // Create notification for the receiver
          transaction.set(notificationsRef.doc(), {
            message: `${fromUserData?.first_name || "Someone"} sent you a contact request.`,
            read: false,
            created_at: now,
          });
        });
      } catch (e) {
        throw new HttpsError("internal", "Failed to send contact request.");
      }
    }),
);

const processContactRequest = onCall(
    withAuth(async (request) => {
      const {id, accept} = request.data;

      if (!id || typeof accept !== "boolean") {
        throw new HttpsError(
            "invalid-argument",
            "Request ID and accept flag are required.",
        );
      }

      const db = admin.firestore();
      const me = request.auth.uid;

      const contactRequestRef = db
          .collection("contact_requests")
          .doc(id);

      await db.runTransaction(async (transaction) => {
        const contactRequestDoc = await transaction.get(contactRequestRef);

        if (!contactRequestDoc.exists) {
          throw new HttpsError("not-found", "Contact request not found.");
        }

        const data = contactRequestDoc.data();
        const {
          from_id,
          to_id,
          from_first_name,
          from_last_name,
          from_avatar_url,
          to_first_name,
          to_last_name,
          to_avatar_url,
        } = data;

        // Ensure current user is the receiver
        if (to_id !== me) {
          throw new HttpsError(
              "permission-denied",
              "You are not allowed to process this request.",
          );
        }

        // Reject → just delete
        if (!accept) {
          transaction.delete(contactRequestRef);
          return;
        }

        const fromUserRef = db.collection("users").doc(from_id);
        const toUserRef = db.collection("users").doc(to_id);

        const fromContactRef = fromUserRef
            .collection("contacts")
            .doc(to_id);

        const toContactRef = toUserRef
            .collection("contacts")
            .doc(from_id);

        const fromContactDoc =
        await transaction.get(fromContactRef);

        if (fromContactDoc.exists) {
          throw new HttpsError(
              "already-exists",
              "Contact already exists.",
          );
        }
        // Create mutual contacts
        transaction.set(fromContactRef, {
          user: {
            id: to_id,
            avatar_url: to_avatar_url,
            first_name: to_first_name,
            last_name: to_last_name,
          },
        });

        transaction.set(toContactRef, {
          user: {
            id: from_id,
            avatar_url: from_avatar_url,
            first_name: from_first_name,
            last_name: from_last_name,
          },
        });

        transaction.set(db.collection("chatrooms").doc(), {
          users: [from_id, to_id],
          users_info: [
            {
              id: from_id,
              unread_count: 0,
              avatar_url: from_avatar_url,
              first_name: from_first_name,
              last_name: from_last_name,
            },
            {
              id: to_id,
              unread_count: 0,
              avatar_url: to_avatar_url,
              first_name: to_first_name,
              last_name: to_last_name,
            },
          ],
          last_message: {
            created_at: admin.firestore.FieldValue.serverTimestamp(),
          },
        });
        // Remove request after processing
        transaction.delete(contactRequestRef);
        transaction.create(db.collection("users").doc(from_id).collection("notifications").doc(), {
          message: `${to_first_name} ${to_last_name} accepted your contact request.`,
          read: false,
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      });
    }),
);


module.exports = {
  processContactRequest,
  sendContactRequest,
};
