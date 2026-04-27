# 🔍 Firestore Document Structure - Verification Checklist

## Collections & Subcollections Found

### 1. Users Collection
**Path:** `/users/{userId}`
**Key Fields:**
- `virtual_wallet_address` ✅ (used in wallet.js:39)
- `fcm_tokens` ✅ (used in triggers.js:24)
- `email` ✅
- `avatar_url` ✅

**Subcollections:**
- `/users/{userId}/secrets/wallet` ✅ (IMPORTANT!)
  - `encrypted_private_key` ✅ (wallet.js:50)
  - `created_at` ✅

- `/users/{userId}/tickets/{ticketId}` ✅
  - `user_id` ✅
  - `transaction_hash` ✅
  - `contract_address` ✅
  - `wallet_address` ✅
  - `event` (object with id, name, start, end, etc.) ✅
  - `used` ✅ (used in refund check - ticketing.js:139)
  - `ticket_id` ✅
  - `quantity` ✅
  - `actual_amount` ✅ (FIAT)
  - `price` ✅
  - `charge_id` ✅ (FIAT - Stripe)
  - `is_fiat` ✅ (true for FIAT, false for USDC)
  - `created_at` ✅
  - `refund_status` ✅ (mentioned in memory - needs verification)

- `/users/{userId}/transactions/{docId}` ✅
  - Various transaction fields

- `/users/{userId}/notifications/{notificationId}` ✅

- `/users/{userId}/contacts/{contactId}` ✅

- `/users/{userId}/feeds/{feedId}` ✅

### 2. Events Collection
**Path:** `/events/{eventId}`
**Key Fields:**
- `user_id` ✅ (organizer)
- `status` ✅ ("editable", "cancelled", "finished")
- `visibility` ✅ ("public", "private")
- `pay_type` ✅ ("USDC", "FIAT", "Free")
- `contract_address` ✅
- `name` ✅
- `description` ✅
- `image_urls` ✅
- `start` ✅
- `end` ✅
- `venue_title` ✅
- `venue_id` ✅
- `tickets` (array of {price, quantity, remaining}) ✅
- `attendee_count` ✅ (from firestore_security_rules.md)
- `attendee_ids` ✅ (from firestore.rules:127)
- `recent_attendees` ✅ (array - from firestore.rules:128)

**Subcollections:**
- `/events/{eventId}/reservations/{userId}` ✅ (ADDED BY FIX #6)
  - `user_id` ✅
  - `ticket_id` ✅
  - `quantity` ✅
  - `status` ✅ ("pending_blockchain", "confirmed_blockchain", "failed_blockchain")
  - `blockchain_tx` ✅
  - `error` ✅ (if failed)
  - `created_at` ✅
  - `confirmed_at` ✅
  - `failed_at` ✅

- `/events/{eventId}/active_viewers/{userId}` ✅

- `/events/{eventId}/live_streams/{streamId}` ✅
  - `organizer_id` ✅
  - `status` ✅
  - `livePlaybackId` ✅
  - `endedAt` ✅

- `/events/{eventId}/reviews/{docId}` ✅

- `/events/{eventId}/invitations/{invId}` ✅

### 3. Other Collections
- `/chatrooms/{roomId}` - Chat rooms
- `/videos/{videoId}` - Videos
- `/bookings/{bookId}` - Vendor bookings
- `/following/{fId}` - Following relationships
- `/contact_requests/{docId}` - Contact requests
- `/realtime_data/{userId}` - Real-time counters
- `/webhook_idempotency/{key}` ✅ (ADDED BY FIX #1, #3)
- `/failed_webhooks/{docId}` ✅ (ADDED BY FIX #3)

---

## ⚠️ FIXES THAT NEED SCHEMA UPDATES

### Issue #1: Double Minting
**Smart Contract Update:** ✅
- Added `fiatPurchaseConfirmed` mapping to UserTicketInfo struct

**Cloud Function Update:** ✅
- Added `/webhook_idempotency/{key}` collection (NEW)
- Added webhook processing tracking

**Status:** NEEDS FIRESTORE SECURITY RULES UPDATE

---

### Issue #3: Webhook Failure
**New Collection:** `/failed_webhooks/{docId}` ✅
- `event_id` ✅
- `type` ✅
- `charge_id` ✅
- `user_id` ✅
- `payload` ✅
- `error` ✅
- `stage` ✅ ("blockchain_purchase" or "ticket_document_creation")
- `failed_at` ✅
- `retry_count` ✅
- `last_error` ✅
- `last_retry_at` ✅
- `status` ✅ ("pending", "recovered")
- `recovered_at` ✅

**Status:** NEEDS FIRESTORE SECURITY RULES UPDATE

---

### Issue #6: Firestore ↔ Blockchain Sync
**New Collection:** `/events/{eventId}/reservations/{userId}` ✅
(See structure above)

**Status:** NEEDS FIRESTORE SECURITY RULES UPDATE

---

### Issue #10: Virtual Wallet Validation
**FIX ISSUE FOUND!** ❌
My implementation was WRONG:
```javascript
// WRONG - I wrote:
.collection("wallet").doc("main").get()

// CORRECT - Should be:
.collection("secrets").doc("wallet").get()

// WRONG field name:
.encrypted_key

// CORRECT field name:
.encrypted_private_key
```

**Status:** NEEDS CODE FIX

---

## Summary of Missing Firestore Security Rules

The following new subcollections need rules added:
1. `/events/{eventId}/reservations/{userId}` - For reservation tracking
2. `/webhook_idempotency/{key}` - For webhook deduplication
3. `users/{userId}/secrets/wallet` - Already exists, might need explicit rules
4. `/failed_webhooks/{docId}` - For webhook error recovery

---

## ❌ Bugs Found in My Implementations

| Issue | Bug | Location | Fix |
|-------|-----|----------|-----|
| #10 | Wrong wallet collection path | transaction.js | Change to `/secrets/wallet` |
| #10 | Wrong field name | transaction.js | Change `encrypted_key` to `encrypted_private_key` |
| #6 | Reservation collection not in rules | firestore.rules | Add rules for reservations |
| #1,#3 | New collections not in rules | firestore.rules | Add rules for webhooks |

---

## Next Steps

1. ✅ Fix Issue #10 wallet collection path and field name
2. ⚠️ Update firestore.rules to include new collections
3. ✅ Verify all other fixes are compatible with schema

