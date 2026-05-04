const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {admin, db, STRIPE_SECRET_KEY} = require("./common/firebase");
const {PermissionDenied, InvalidArgumentError} = require("./common/errors");
const {FieldValue} = require("firebase-admin/firestore");
const z = require("zod");
const {logger} = require("firebase-functions");
const {Stripe} = require("stripe");

const COMMISSION_RATE = 0.05;

// --- Collection name mapping ---
const categoryToCollection = {
  venue: "venues",
  catering: "caterings",
  decoration: "decorations",
};

// =============================================
// Create vendor profile (Step 1 of registration)
// =============================================
const createVendorProfile = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const schema = z.object({
        business_name: z.string().min(1),
        phone: z.string().min(1),
        email: z.string().email(),
        address: z.string().min(1),
        city: z.string().min(1),
        state: z.string().min(1),
        country: z.string().min(1),
        category: z.enum(["venue", "catering", "decoration"]),
      }).strict();

      try {
        schema.parse(request.data);
      } catch (e) {
        logger.error(e);
        throw new InvalidArgumentError();
      }

      const uid = request.auth.uid;
      const profileRef = db
          .collection("users")
          .doc(uid)
          .collection("vendor_profile")
          .doc("profile");

      await profileRef.set({
        ...request.data,
        commission_rate: COMMISSION_RATE,
        status: "pending",
        created_at: FieldValue.serverTimestamp(),
      });

      return {success: true};
    }),
);

// =============================================
// Create a vendor listing (Step 5 — Go Live)
// =============================================
const createVendorListing = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const schema = z.object({
        title: z.string().min(1),
        description: z.string().min(1).max(300),
        image_urls: z.array(z.string()).min(1).max(10),
        availability: z.string().optional(),
        // 'both' lets a vendor expose two prices on the same listing —
        // event creators pick which they want at booking time.
        price_type: z.enum(["perPerson", "perEvent", "both"]),
        // Legacy single price — optional now; either kept for backward
        // compat or omitted entirely when only the dedicated fields are set.
        price: z.number().positive().optional(),
        price_per_person: z.number().positive().optional(),
        price_per_event: z.number().positive().optional(),
        capacity: z.number().int().positive().optional(),
        website_url: z.string().optional(),
        instagram_url: z.string().optional(),
        tiktok_url: z.string().optional(),
        listing_type: z.enum(["venue", "catering", "decoration"]).optional(),
        phone_number: z.string().min(1),
        email: z.string().email(),
        address: z.string().min(1),
        city: z.string().min(1),
        state: z.string().min(1),
        zip_code: z.string().min(1),
        full_address: z.string().min(1),
        latitude: z.number(),
        longitude: z.number(),
      });

      try {
        schema.parse(request.data);
      } catch (e) {
        logger.error(e);
        throw new InvalidArgumentError();
      }

      // Cross-field price validation: each model requires its corresponding
      // price field(s) to be set (and positive).
      const ppp = request.data.price_per_person;
      const ppe = request.data.price_per_event;
      const legacyPrice = request.data.price;
      if (request.data.price_type === "perPerson") {
        if (!ppp && !legacyPrice) {
          throw new HttpsError(
              "invalid-argument",
              "price_per_person is required for perPerson listings",
          );
        }
      } else if (request.data.price_type === "perEvent") {
        if (!ppe && !legacyPrice) {
          throw new HttpsError(
              "invalid-argument",
              "price_per_event is required for perEvent listings",
          );
        }
      } else if (request.data.price_type === "both") {
        if (!ppp || !ppe) {
          throw new HttpsError(
              "invalid-argument",
              "Both price_per_person and price_per_event are required when price_type is 'both'",
          );
        }
      }

      const uid = request.auth.uid;

      // Check vendor profile exists
      const profileDoc = await db
          .collection("users")
          .doc(uid)
          .collection("vendor_profile")
          .doc("profile")
          .get();

      if (!profileDoc.exists) {
        throw new HttpsError("failed-precondition", "Vendor profile not found");
      }

      const profile = profileDoc.data();
      const listingCategory = request.data.listing_type || profile.category;
      const collection = categoryToCollection[listingCategory];
      if (!collection) {
        throw new HttpsError("failed-precondition", "Invalid category");
      }

      // Check Stripe onboarding
      const userDoc = await db.collection("users").doc(uid).get();
      if (!userDoc.data().onboarding_finished) {
        throw new HttpsError(
            "failed-precondition",
            "Stripe onboarding not completed",
        );
      }

      // Resolve the canonical price-per-person / price-per-event values:
      // prefer the explicit fields, fall back to the legacy `price` based on
      // the selected model so older callers keep working.
      let resolvedPricePerPerson = ppp;
      let resolvedPricePerEvent = ppe;
      if (request.data.price_type === "perPerson" && resolvedPricePerPerson == null) {
        resolvedPricePerPerson = legacyPrice;
      }
      if (request.data.price_type === "perEvent" && resolvedPricePerEvent == null) {
        resolvedPricePerEvent = legacyPrice;
      }
      // The legacy single `price` field is kept populated for read-side
      // compatibility. For 'both' we default it to the per-event price.
      const legacyPriceOut =
        request.data.price_type === "perPerson"
          ? resolvedPricePerPerson
          : resolvedPricePerEvent;

      // Build listing data
      const listingData = {
        vendor_id: uid,
        listing_type: listingCategory,
        title: request.data.title,
        description: request.data.description,
        image_urls: request.data.image_urls,
        availability: request.data.availability ?? "",
        price_type: request.data.price_type,
        price: legacyPriceOut,
        phone_number: request.data.phone_number,
        email: request.data.email,
        address: request.data.address,
        city: request.data.city,
        state: request.data.state,
        zip_code: request.data.zip_code,
        full_address: request.data.full_address,
        latitude: request.data.latitude,
        longitude: request.data.longitude,
        website_url: request.data.website_url ?? "",
        instagram_url: request.data.instagram_url ?? "",
        tiktok_url: request.data.tiktok_url ?? "",
        average_rating: 0,
        review_amount: 0,
        type: listingCategory,
        created_at: FieldValue.serverTimestamp(),
      };

      // Set the dedicated per-person / per-event fields whenever applicable.
      if (resolvedPricePerPerson != null) {
        listingData.price_per_person = resolvedPricePerPerson;
      }
      if (resolvedPricePerEvent != null) {
        listingData.price_per_event = resolvedPricePerEvent;
      }
      if (request.data.capacity) {
        listingData.capacity = request.data.capacity;
      }

      // Create in the marketplace collection
      const listingRef = await db.collection(collection).add(listingData);

      // Create reference in user's services subcollection
      await db
          .collection("users")
          .doc(uid)
          .collection("services")
          .doc(listingRef.id)
          .set({
            listing_id: listingRef.id,
            listing_type: listingCategory,
            created_at: FieldValue.serverTimestamp(),
          });

      // Mark vendor as verified + flag user as vendor
      await Promise.all([
        profileDoc.ref.update({status: "verified"}),
        db.collection("users").doc(uid).update({is_vendor: true}),
      ]);

      return {success: true, listing_id: listingRef.id};
    }),
);

// =============================================
// Update a vendor listing
// =============================================
const updateVendorListing = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {listing_id, ...updateData} = request.data;
      if (!listing_id) {
        throw new HttpsError("invalid-argument", "listing_id required");
      }

      const uid = request.auth.uid;
      const profileDoc = await db
          .collection("users")
          .doc(uid)
          .collection("vendor_profile")
          .doc("profile")
          .get();

      if (!profileDoc.exists) {
        throw new PermissionDenied();
      }

      const collection = categoryToCollection[profileDoc.data().category];
      const listingDoc = await db.collection(collection).doc(listing_id).get();

      if (!listingDoc.exists || listingDoc.data().vendor_id !== uid) {
        throw new PermissionDenied();
      }

      // Rebuild price fields based on the new pricing model. The client may
      // send `price_per_person` and `price_per_event` directly (preferred)
      // or fall back to the legacy single `price` field. For 'both' we keep
      // both fields; for single-mode we clear the irrelevant one.
      const cleaned = {...updateData};
      if (cleaned.price_type) {
        const ppp = cleaned.price_per_person;
        const ppe = cleaned.price_per_event;
        const legacy = cleaned.price;

        if (cleaned.price_type === "perPerson") {
          if (ppp == null && legacy != null) {
            cleaned.price_per_person = legacy;
          }
          // Drop the per-event price since this listing is per-person only.
          cleaned.price_per_event = null;
          cleaned.price = cleaned.price_per_person ?? legacy;
        } else if (cleaned.price_type === "perEvent") {
          if (ppe == null && legacy != null) {
            cleaned.price_per_event = legacy;
          }
          cleaned.price_per_person = null;
          cleaned.price = cleaned.price_per_event ?? legacy;
        } else if (cleaned.price_type === "both") {
          // Both prices required — keep whatever was sent and update the
          // legacy `price` field with the per-event value for read-side compat.
          cleaned.price = ppe ?? cleaned.price_per_event ?? legacy;
        }
      }

      cleaned.updated_at = FieldValue.serverTimestamp();
      await db.collection(collection).doc(listing_id).update(cleaned);

      return {success: true};
    }),
);

// =============================================
// Delete a vendor listing
// =============================================
const deleteVendorListing = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {listing_id} = request.data;
      if (!listing_id) {
        throw new HttpsError("invalid-argument", "listing_id required");
      }

      const uid = request.auth.uid;
      const profileDoc = await db
          .collection("users")
          .doc(uid)
          .collection("vendor_profile")
          .doc("profile")
          .get();

      if (!profileDoc.exists) {
        throw new PermissionDenied();
      }

      const collection = categoryToCollection[profileDoc.data().category];
      const listingDoc = await db.collection(collection).doc(listing_id).get();

      if (!listingDoc.exists || listingDoc.data().vendor_id !== uid) {
        throw new PermissionDenied();
      }

      const batch = db.batch();

      // Delete listing
      batch.delete(listingDoc.ref);

      // Delete service reference
      batch.delete(
          db.collection("users").doc(uid).collection("services").doc(listing_id),
      );

      // Cancel pending bookings for this listing
      const pendingBookings = await db
          .collection("bookings")
          .where("listing_id", "==", listing_id)
          .where("status", "==", "pending")
          .get();

      pendingBookings.forEach((doc) => {
        batch.update(doc.ref, {
          status: "cancelled",
          updated_at: FieldValue.serverTimestamp(),
        });
      });

      await batch.commit();
      return {success: true};
    }),
);

// =============================================
// Create a booking (customer side)
// =============================================
const createBooking = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const schema = z.object({
        vendor_id: z.string().min(1),
        event_id: z.string().min(1),
        listing_id: z.string().min(1),
        listing_type: z.enum(["venue", "catering", "decoration"]),
        listing_title: z.string().min(1),
        price: z.number().positive(),
        // Customer can counter-offer; if accepted, this becomes the booking's
        // actual price.
        proposed_price: z.number().positive().optional(),
        notes: z.string().optional(),
        event_date: z.number().optional(),
        event_end_date: z.number().optional(),
        persons: z.number().int().positive().optional(),
      });

      try {
        schema.parse(request.data);
      } catch (e) {
        logger.error(e);
        throw new InvalidArgumentError();
      }

      const uid = request.auth.uid;
      const price = request.data.price;
      const proposedPrice = request.data.proposed_price ?? null;
      // The amount the vendor will actually receive (and the customer will
      // actually be charged) is the proposed price when present, otherwise
      // the list price. Persist commission/payout from THAT amount so the
      // vendor's request screen shows the real number from the moment the
      // request lands — instead of showing a list-price-based payout that
      // only gets corrected on accept.
      const effectivePrice = proposedPrice != null ? proposedPrice : price;
      const commissionAmount =
        Math.round(effectivePrice * COMMISSION_RATE * 100) / 100;
      const vendorPayout =
        Math.round((effectivePrice - commissionAmount) * 100) / 100;

      const bookingRef = await db.collection("bookings").add({
        vendor_id: request.data.vendor_id,
        customer_id: uid,
        event_id: request.data.event_id,
        listing_id: request.data.listing_id,
        listing_type: request.data.listing_type,
        listing_title: request.data.listing_title,
        price,
        // Persist the proposed price so the vendor sees it on their
        // booking response screen and so respondToBooking can promote it
        // to the actual price on accept.
        proposed_price: request.data.proposed_price ?? null,
        commission_amount: commissionAmount,
        vendor_payout: vendorPayout,
        status: "pending",
        payout_status: "pending",
        notes: request.data.notes ?? "",
        event_date: request.data.event_date ?
          admin.firestore.Timestamp.fromMillis(request.data.event_date * 1000) :
          null,
        event_end_date: request.data.event_end_date ?
          admin.firestore.Timestamp.fromMillis(request.data.event_end_date * 1000) :
          null,
        persons: request.data.persons ?? null,
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
      });

      // Notification is sent by onBookingCreated trigger in triggers.js

      return {success: true, booking_id: bookingRef.id};
    }),
);

// =============================================
// Respond to booking (vendor confirms/declines)
// =============================================
const respondToBooking = onCall(
    {secrets: [STRIPE_SECRET_KEY] /* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {booking_id, accept, message} = request.data;
      if (!booking_id || typeof accept !== "boolean") {
        throw new HttpsError("invalid-argument", "booking_id and accept required");
      }

      const uid = request.auth.uid;
      const bookingDoc = await db.collection("bookings").doc(booking_id).get();

      if (!bookingDoc.exists) {
        throw new HttpsError("not-found", "Booking not found");
      }

      const booking = bookingDoc.data();
      if (booking.vendor_id !== uid) {
        throw new PermissionDenied();
      }
      if (booking.status !== "pending") {
        throw new HttpsError("failed-precondition", "Booking is not pending");
      }

      if (accept) {
        // If the customer counter-offered, accepting that proposal binds the
        // booking to that lower amount. Use proposed_price for Stripe and
        // for commission/payout, but keep booking.price intact so the UI
        // can still display the original list price (e.g. as a strikethrough
        // on the customer's payment sheet).
        const finalPrice = booking.proposed_price != null
          ? booking.proposed_price
          : booking.price;
        const finalCommission = Math.round(finalPrice * COMMISSION_RATE * 100) / 100;
        const finalVendorPayout = Math.round((finalPrice - finalCommission) * 100) / 100;

        // Create Stripe PaymentIntent — money goes to platform account.
        // Vendor payout happens after the event ends.
        const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
          apiVersion: "2024-06-20",
        });

        const paymentIntent = await stripe.paymentIntents.create({
          amount: Math.round(finalPrice * 100), // cents
          currency: "usd",
          metadata: {
            type: "booking",
            booking_id,
            vendor_id: uid,
            customer_id: booking.customer_id,
          },
        });

        await bookingDoc.ref.update({
          status: "confirmed",
          // Recompute commission/payout based on the agreed price so
          // downstream payout logic uses the right amount.
          commission_amount: finalCommission,
          vendor_payout: finalVendorPayout,
          payment_intent_id: paymentIntent.id,
          vendor_message: message || "",
          payout_status: "pending",
          updated_at: FieldValue.serverTimestamp(),
        });

        // Notification is sent by onBookingUpdated trigger in triggers.js

        return {success: true, payment_intent_id: paymentIntent.id, client_secret: paymentIntent.client_secret};
      } else {
        await bookingDoc.ref.update({
          status: "cancelled",
          vendor_message: message || "",
          updated_at: FieldValue.serverTimestamp(),
        });

        // Notification is sent by onBookingUpdated trigger in triggers.js

        return {success: true};
      }
    }),
);

// =============================================
// Get payment sheet params for a confirmed booking (customer side)
// =============================================
const getBookingPaymentSheet = onCall(
    {secrets: [STRIPE_SECRET_KEY] /* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {booking_id} = request.data;
      if (!booking_id) {
        throw new HttpsError("invalid-argument", "booking_id required");
      }

      const uid = request.auth.uid;
      const bookingDoc = await db.collection("bookings").doc(booking_id).get();

      if (!bookingDoc.exists) {
        throw new HttpsError("not-found", "Booking not found");
      }

      const booking = bookingDoc.data();
      if (booking.customer_id !== uid) {
        throw new PermissionDenied();
      }
      if (booking.status !== "confirmed") {
        throw new HttpsError("failed-precondition", "Booking is not confirmed");
      }
      if (!booking.payment_intent_id) {
        throw new HttpsError("failed-precondition", "No payment intent found");
      }

      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });

      // Get or create Stripe customer
      const searchResult = await stripe.customers.search({
        query: `email:"${request.auth.token.email}"`,
      });
      let customer;
      if (searchResult.data.length === 0) {
        customer = await stripe.customers.create({
          email: request.auth.token.email,
        });
      } else {
        customer = searchResult.data[0];
      }

      // Update the PaymentIntent with the customer
      await stripe.paymentIntents.update(booking.payment_intent_id, {
        customer: customer.id,
      });

      // Create ephemeral key
      const ephemeralKey = await stripe.ephemeralKeys.create(
          {customer: customer.id},
          {apiVersion: "2024-06-20"},
      );

      // Retrieve the PaymentIntent to get the client_secret
      const paymentIntent = await stripe.paymentIntents.retrieve(
          booking.payment_intent_id,
      );

      return {
        clientSecret: paymentIntent.client_secret,
        ephemeralKey: ephemeralKey.secret,
        customer: customer.id,
        paymentIntentId: paymentIntent.id,
      };
    }),
);

// =============================================
// Complete booking after successful payment (customer side)
// =============================================
const completeBookingPayment = onCall(
    {secrets: [STRIPE_SECRET_KEY] /* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {booking_id} = request.data;
      if (!booking_id) {
        throw new HttpsError("invalid-argument", "booking_id required");
      }

      const uid = request.auth.uid;
      const bookingDoc = await db.collection("bookings").doc(booking_id).get();

      if (!bookingDoc.exists) {
        throw new HttpsError("not-found", "Booking not found");
      }

      const booking = bookingDoc.data();
      if (booking.customer_id !== uid) {
        throw new PermissionDenied();
      }
      if (booking.status !== "confirmed") {
        throw new HttpsError("failed-precondition", "Booking is not confirmed");
      }

      // Verify payment was actually successful
      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      const paymentIntent = await stripe.paymentIntents.retrieve(
          booking.payment_intent_id,
      );
      if (paymentIntent.status !== "succeeded") {
        throw new HttpsError("failed-precondition", "Payment has not succeeded");
      }

      // Get the charge ID from the PaymentIntent for later payout transfer
      const chargeId = paymentIntent.latest_charge;

      await bookingDoc.ref.update({
        status: "completed",
        charge_id: chargeId || null,
        updated_at: FieldValue.serverTimestamp(),
      });

      // Link the booked service to the event
      const eventRef = db.collection("events").doc(booking.event_id);
      const listingType = booking.listing_type;
      const listingId = booking.listing_id;

      const collection = categoryToCollection[listingType];
      if (collection && listingId) {
        const listingDoc = await db.collection(collection).doc(listingId).get();
        const listingData = listingDoc.exists ? listingDoc.data() : {};

        const eventUpdate = {};
        if (listingType === "venue") {
          eventUpdate.venue_id = listingId;
          eventUpdate.venue_title = listingData.title || booking.listing_title;
          eventUpdate.full_address = listingData.full_address || "";
          eventUpdate.latitude = listingData.latitude != null ? listingData.latitude : null;
          eventUpdate.longitude = listingData.longitude != null ? listingData.longitude : null;
          eventUpdate.is_custom_venue = false;
        } else if (listingType === "catering") {
          eventUpdate.catering_id = listingId;
        } else if (listingType === "decoration") {
          eventUpdate.decoration_id = listingId;
        }

        if (Object.keys(eventUpdate).length > 0) {
          await eventRef.update(eventUpdate);
        }
      }

      return {success: true};
    }),
);

// =============================================
// Submit a review for a listing or event
// =============================================
const submitReview = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const schema = z.object({
        type: z.enum(["event_review", "service_review"]),
        event_id: z.string().min(1).optional(),
        listing_id: z.string().min(1).optional(),
        listing_type: z.enum(["venue", "catering", "decoration"]).optional(),
        rating: z.number().int().min(1).max(5),
        notification_id: z.string().min(1).optional(),
        notification_path: z.string().min(1).optional(),
      }).refine(
          (d) => d.type === "event_review" ? !!d.event_id : (!!d.listing_id && !!d.listing_type),
          {message: "Missing required fields for review type"},
      );

      try {
        schema.parse(request.data);
      } catch (e) {
        logger.error(e);
        throw new InvalidArgumentError();
      }

      const uid = request.auth.uid;
      const {type, rating} = request.data;
      const batch = db.batch();

      if (type === "event_review") {
        const eventRef = db.collection("events").doc(request.data.event_id);
        const eventDoc = await eventRef.get();
        if (!eventDoc.exists) {
          throw new HttpsError("not-found", "Event not found");
        }

        const reviewRef = eventRef.collection("reviews").doc();
        batch.set(reviewRef, {
          event_id: request.data.event_id,
          user_id: uid,
          rating,
          content: "",
          created_at: FieldValue.serverTimestamp(),
        });
      } else {
        const collection = categoryToCollection[request.data.listing_type];
        if (!collection) {
          throw new HttpsError("invalid-argument", "Invalid listing type");
        }

        const listingRef = db.collection(collection).doc(request.data.listing_id);
        const listingDoc = await listingRef.get();
        if (!listingDoc.exists) {
          throw new HttpsError("not-found", "Listing not found");
        }

        const reviewRef = listingRef.collection("reviews").doc();
        batch.set(reviewRef, {
          listing_id: request.data.listing_id,
          listing_type: request.data.listing_type,
          user_id: uid,
          rating,
          content: "",
          created_at: FieldValue.serverTimestamp(),
        });

        // Update average rating on the listing
        const currentReviewAmount = listingDoc.data().review_amount ?? 0;
        const currentAverageRating = listingDoc.data().average_rating ?? 0;
        const newReviewCount = currentReviewAmount + 1;
        const newAverageRating =
            Math.round(
                (currentAverageRating * currentReviewAmount + rating) /
                newReviewCount * 10,
            ) / 10;
        batch.update(listingRef, {
          average_rating: newAverageRating,
          review_amount: newReviewCount,
        });
      }

      // Mark notification as reviewed
      if (request.data.notification_path) {
        const notifRef = db.doc(request.data.notification_path);
        batch.update(notifRef, {reviewed: true});
      }

      await batch.commit();
      return {success: true};
    }),
);

module.exports = {
  createVendorProfile,
  createVendorListing,
  updateVendorListing,
  deleteVendorListing,
  createBooking,
  respondToBooking,
  getBookingPaymentSheet,
  completeBookingPayment,
  submitReview,
};
