const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {admin, db} = require("./common/firebase");
const {Filter, FieldValue} = require("firebase-admin/firestore");

const sendContactRequest = onCall(
    {/* enforceAppCheck: true */},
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
      const fromUserRef = db.collection("users").doc(me);
      const toUserRef = db.collection("users").doc(contact_id);
      // Deterministic ID prevents duplicates from rapid double-taps
      const requestDocId = `${me}_${contact_id}`;
      const contactRequestRef = db.collection("contact_requests").doc(requestDocId);
      const notifDocId = `contact_request_${me}_${contact_id}`;
      const notifRef = db.collection("users").doc(contact_id)
          .collection("notifications").doc(notifDocId);

      try {
        await db.runTransaction(async (transaction) => {
          // Check for existing request INSIDE the transaction
          const existingRequest = await transaction.get(contactRequestRef);
          if (existingRequest.exists) {
            throw new HttpsError("already-exists", "Contact request already sent.");
          }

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

          // Create contact request with deterministic ID
          transaction.set(contactRequestRef, {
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

          // Create notification with deterministic ID
          transaction.set(notifRef, {
            message: `'${fromUserData?.first_name || "Someone"}' sent you a contact request.`,
            read: false,
            created_at: now,
          });
        });
      } catch (e) {
        if (e instanceof HttpsError) throw e;
        throw new HttpsError("internal", "Failed to send contact request.");
      }
    }),
);

const processContactRequest = onCall(
    {/* enforceAppCheck: true */},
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
        // Deterministic ID prevents duplicate notifications
        const acceptNotifId = `contact_accepted_${to_id}_${from_id}`;
        transaction.set(db.collection("users").doc(from_id).collection("notifications").doc(acceptNotifId), {
          message: `'${to_first_name} ${to_last_name}' accepted your contact request.`,
          read: false,
          type: "contact_accepted",
          created_at: admin.firestore.FieldValue.serverTimestamp(),
          data: {
            accepter_id: to_id,
            accepter_first_name: to_first_name,
            accepter_last_name: to_last_name,
          },
        });
      });
    }),
);


const deleteChatroom = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {chatroomId} = request.data;

      if (!chatroomId) {
        throw new HttpsError("invalid-argument", "Chatroom ID required");
      }

      const chatroomRef = db.collection("chatrooms").doc(chatroomId);
      const chatroomSnap = await chatroomRef.get();

      if (!chatroomSnap.exists) {
        throw new HttpsError("not-found", "Chatroom not found");
      }

      const chatroomData = chatroomSnap.data();
      const users = chatroomData.users || [];

      // Verify user is part of this chatroom
      if (!users.includes(request.auth.uid)) {
        throw new HttpsError("permission-denied", "Not a member of this chatroom");
      }

      // Mark chatroom as deleted for this user only (don't delete for other user)
      await chatroomRef.update({
        deleted_by: FieldValue.arrayUnion([request.auth.uid]),
      });

      return {success: true, message: "Chat history deleted"};
    }),
);

const startChat = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {contactId} = request.data;
      const myId = request.auth.uid;

      if (!contactId) {
        throw new HttpsError("invalid-argument", "Contact ID required");
      }

      if (contactId === myId) {
        throw new HttpsError("invalid-argument", "Cannot chat with yourself");
      }

      // Check if chatroom already exists
      const existingChatroom = await db
          .collection("chatrooms")
          .where(Filter.or(
              Filter("users", "==", [myId, contactId]),
              Filter("users", "==", [contactId, myId]),
          ))
          .limit(1)
          .get();

      if (existingChatroom.docs.length > 0) {
        const chatroomId = existingChatroom.docs[0].id;
        const chatroomData = existingChatroom.docs[0].data();

        // If user had deleted this chatroom, restore it for them
        if (chatroomData.deleted_by && chatroomData.deleted_by.includes(myId)) {
          await db.collection("chatrooms").doc(chatroomId).update({
            deleted_by: FieldValue.arrayRemove([myId]),
          });
        }

        return {success: true, chatroomId: chatroomId};
      }

      // Get both user data to create chatroom
      const [myDoc, contactDoc] = await db.getAll(
          db.collection("users").doc(myId),
          db.collection("users").doc(contactId),
      );

      if (!myDoc.exists || !contactDoc.exists) {
        throw new HttpsError("not-found", "User not found");
      }

      const myData = myDoc.data();
      const contactData = contactDoc.data();

      // Create new chatroom
      const chatroomRef = db.collection("chatrooms").doc();
      await chatroomRef.set({
        users: [myId, contactId],
        users_info: [
          {
            id: myId,
            unread_count: 0,
            avatar_url: myData.avatar_url || "",
            first_name: myData.first_name || "",
            last_name: myData.last_name || "",
          },
          {
            id: contactId,
            unread_count: 0,
            avatar_url: contactData.avatar_url || "",
            first_name: contactData.first_name || "",
            last_name: contactData.last_name || "",
          },
        ],
      });

      return {success: true, chatroomId: chatroomRef.id};
    }),
);

module.exports = {
  processContactRequest,
  sendContactRequest,
  deleteChatroom,
  startChat,
};
