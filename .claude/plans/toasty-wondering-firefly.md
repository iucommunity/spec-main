# Multi-Feature Update: DateTime Picker, Ticket Validation, Attendees Fix, Notifications

## Context

Four related improvements requested:
1. **DateTime picker**: Replace single range picker with two separate start/end components with time constraints
2. **Add ticket validation**: Show dialog if payment option not selected when adding a ticket
3. **Attendees widget fixes**: Make visible to all users (not just creator), fix avatar circle styling
4. **Notifications**: Add detail dialogs for ticket/refund notifications, fix badge clearing

---

## 1. DateTime Picker — Two Separate Components

**Problem**: Currently uses `showOmniDateTimeRangePicker` (single dialog with tabs). User wants 2 visible picker input fields.

**Files**:
- `lib/common/components/new/datetime_range.dart` — Replace `DateTimeRangeSelector` with `StartEndDateTimeSelector`

**Approach**: Replace the single `DateTimeRangeSelector` widget with a new widget containing two `CupertinoTextField` inputs (Start / End). Each opens `showOmniDateTimePicker` (single picker). The widget manages start/end state internally and enforces constraints:

- **Start picker**: `firstDate` = now. If today is selected, time must be >= now + 5 minutes. After picking, snap time forward if needed.
- **End picker**: `firstDate` = selected start date. Time must be >= start time + 15 minutes. After picking, snap time forward if needed.

**Key constraint logic**:
```dart
// After start pick: enforce 5-min minimum from now
if (picked is same day as now && picked.isBefore(now.add(5 min))) {
  picked = now.add(5 min);
}
// After end pick: enforce 15-min after start
if (picked.isBefore(start.add(15 min))) {
  picked = start.add(15 min);
}
```

**Update caller** in `create_event_page.dart` line 176: use the new widget name.

---

## 2. Add Ticket — Payment Option Validation

**Problem**: `_addTicket()` in `create_event_page_mixin.dart` silently returns if `payType == null` (line 45). User wants a dialog shown.

**File**: `lib/features/my_events/create_event/create_event_page_mixin.dart`

**Change**: Replace `if (payType == null) return;` (line 45) with:
```dart
if (payType == null) {
  AppHelper.showAlert(
    context: context,
    content: 'Please select a payment option (USD or USDC) before adding tickets',
  );
  return;
}
```

---

## 3. Attendees Widget Fixes

### 3a. Visibility: All users should see attendee counts

**Root cause**: The `EventAttendeesWidget` queries `collectionGroup('tickets')` from the client. Firestore security rules likely restrict ticket reads to the document owner (`users/{userId}/tickets` where `userId == auth.uid`). This means the query only returns the current user's own tickets, not all tickets for the event.

**Fix**: Move attendee data onto the event document itself (which is already readable by all users). Store `attendee_count` and `recent_attendees` on the event doc, updated by backend triggers.

**Backend changes** (`functions/src/triggers.js`):

**In `onTicketCreated`** (line 118): After the notification, also update the event doc:
```js
// Fetch buyer info for recent_attendees
const buyerDoc = await db.collection("users").doc(e.params.userId).get();
const buyerData = buyerDoc.data();
const eventRef = db.collection("events").doc(e.data.data().event.id);
const eventDoc = await eventRef.get();
const currentAttendees = eventDoc.data().recent_attendees || [];
const updates = {
  attendee_count: FieldValue.increment(e.data.data().quantity),
};
// Add buyer to recent_attendees if not already present and < 4
if (currentAttendees.length < 4 && !currentAttendees.some(a => a.id === e.params.userId)) {
  updates.recent_attendees = FieldValue.arrayUnion([{
    id: e.params.userId,
    avatar_url: buyerData?.avatar_url || '',
    first_name: buyerData?.first_name || '',
  }]);
}
await eventRef.update(updates);
```

**Add `onTicketDeleted`** trigger: Decrement `attendee_count` by the ticket's quantity.
```js
const onTicketDeleted = onDocumentDeleted(
  "users/{userId}/tickets/{ticketId}",
  async (e) => {
    const data = e.data.data();
    if (data?.event?.id) {
      await db.collection("events").doc(data.event.id).update({
        attendee_count: FieldValue.increment(-data.quantity),
      });
    }
  }
);
```

**Flutter model** (`lib/core/models/event_model.dart`):
- Add `int attendeeCount` field (from `attendee_count`, default 0)
- Add `List<Map<String, String>> recentAttendees` field (from `recent_attendees`, default [])

**Flutter widget** (`lib/common/widgets/event_attendees_widget.dart`):
- Change from querying Firestore to reading from passed-in data
- New signature: `EventAttendeesWidget({required int attendeeCount, required List<RecentAttendee> recentAttendees, ...})`
- Remove all Firestore queries from the widget
- All callers already have the EventModel, so they pass `event.attendeeCount` and `event.recentAttendees`

**Update all callers** (5 files):
- `full_image_event_widget.dart`: pass `event.attendeeCount`, `event.recentAttendees`
- `event_item.dart`: same
- `discover_event_item.dart`: same
- `browse_event_page.dart`: same
- `my_event_detail_page.dart`: same

**`attendees_bottom_sheet.dart`**: Keep the Firestore `collectionGroup` query here — it's only used on detail pages by the organizer (who has access), or we can add a Cloud Function to fetch attendees for any event.

Actually, simpler approach for the bottom sheet: query tickets via a callable Cloud Function that runs with admin privileges. OR, if the organizer is the only one who needs the "View All" button, keep it as-is. For non-organizers on `browse_event_page.dart`, don't show the "View All" button (they can see the count + avatars from event doc data, which is sufficient).

### 3b. Avatar circle styling fix

**Problem**: At small radii (12px), the `AvatarWidget`'s outer `Container` border (2px) + `BoxShadow` looks disproportionate.

**File**: `lib/common/widgets/event_attendees_widget.dart`

**Fix**: The `AvatarWidget` already handles circles correctly (uses `BoxShape.circle`, `CircleAvatar`). The issue is the `border: Border.all(width: 2)` and `boxShadow` with `blurRadius: 16` look bad at small sizes. Two options:

**Option A** (preferred): Scale border width and shadow with radius in `AvatarWidget`:
```dart
border: Border.all(
  color: AppColors.glassBorderBlue,
  width: radius >= 20 ? 2 : 1.5,
),
boxShadow: [
  BoxShadow(
    color: Color(0x304A7DFF),
    blurRadius: radius >= 20 ? 16 : 8,
    spreadRadius: 0,
  ),
],
```

**Option B**: Keep `AvatarWidget` unchanged, override in the attendees widget by wrapping with a custom container. Less clean.

Going with **Option A** — small tweak to `avatar_widget.dart`.

---

## 4. Notification Improvements

### 4a. Structured notification data + detail dialogs

**Problem**: Notification docs only store `{message, read, created_at}`. No structured data to show details.

**Backend** (`functions/src/triggers.js` — `onTicketCreated`, line 118):
Update the notification to include structured data:
```js
await db.collection("users").doc(event.data().user_id).collection("notifications").add({
  created_at: FieldValue.serverTimestamp(),
  read: false,
  type: 'ticket_purchase',
  message: `${e.data.data().quantity} tickets has been purchased for ${e.data.data().event.name}`,
  data: {
    buyer_id: e.params.userId,
    event_id: e.data.data().event.id,
    event_name: e.data.data().event.name,
    quantity: e.data.data().quantity,
    ticket_id: e.data.data().ticket_id,
    price: e.data.data().price,
    is_fiat: e.data.data().is_fiat,
  },
});
```

**Similarly for refund notifications** — when a refund happens, add a notification to the event organizer with `type: 'refund'` and structured data.

**Backend** (`functions/src/ticketing.js` — `refundTicket`):
After the refund batch, also create a notification for the event organizer:
```js
// Fetch event to get organizer
const eventDoc = await db.collection("events").doc(ticketData.event.id).get();
batch.set(
  db.collection("users").doc(eventDoc.data().user_id).collection("notifications").doc(),
  {
    created_at: admin.firestore.FieldValue.serverTimestamp(),
    read: false,
    type: 'refund',
    message: `${ticketData.quantity} tickets refunded for ${ticketData.event.name}`,
    data: {
      buyer_id: request.auth.uid,
      event_id: ticketData.event.id,
      event_name: ticketData.event.name,
      quantity: ticketData.quantity,
      price: ticketData.price,
    },
  }
);
```

**Also for event cancellation** and **event ended** notifications in `onEventUpdate` — add `type` and `data` fields.

**Flutter — New notification detail dialog**:
Create `lib/features/notifications/notification_detail_dialog.dart`:

For `ticket_purchase` and `refund` types, show a dialog with:
- Buyer's avatar + name (fetched from `data.buyer_id`)
- Event name
- Ticket quantity and price
- Type label ("Ticket Purchase" / "Refund")

**Flutter — Update `notification.dart`**:
- In `_routeForMessage` / tap handler: check for `type` field in notification data
- For 'ticket_purchase' and 'refund': show the detail dialog instead of navigating
- For other types: keep existing route behavior (invitations, contacts)
- For 'event_cancelled' and 'event_ended': navigate to event detail page

### 4b. Fix notification badge clearing

**Problem**: Badge only clears in `dispose()` (when leaving). Should clear immediately on entering the page.

**File**: `lib/features/notifications/notification.dart`

**Fix**: Move `_markAllNotificationsRead()` call to `initState()`:
```dart
@override
void initState() {
  super.initState();
  _markAllNotificationsRead();
}
```
Remove from `dispose()`. This clears the badge count as soon as the user opens notifications.

Also, immediately reset the local `ValueNotifier` for instant UI update:
```dart
@override
void initState() {
  super.initState();
  AppHelper.notificationCount.value = 0;
  _markAllNotificationsRead();
}
```

---

## Files Summary

| File | Change |
|---|---|
| `lib/common/components/new/datetime_range.dart` | Replace range picker with 2 separate start/end pickers |
| `lib/features/my_events/create_event/create_event_page.dart` | Update widget name if changed |
| `lib/features/my_events/create_event/create_event_page_mixin.dart` | Add payment validation dialog in `_addTicket()` |
| `functions/src/triggers.js` | Add attendee data to event doc in `onTicketCreated`, add `onTicketDeleted`, add structured notification data |
| `functions/src/ticketing.js` | Add refund notification to organizer |
| `lib/core/models/event_model.dart` | Add `attendeeCount`, `recentAttendees` fields |
| `lib/common/widgets/event_attendees_widget.dart` | Read from model instead of querying, accept data as params |
| `lib/common/widgets/attendees_bottom_sheet.dart` | Keep for organizer "View All" only |
| `lib/common/widgets/avatar_widget.dart` | Scale border/shadow with radius for small sizes |
| `lib/common/widgets/full_image_event_widget.dart` | Pass event data to attendees widget |
| `lib/features/explore_events/widgets/event_item.dart` | Pass event data to attendees widget |
| `lib/features/explore_events/all_events/widgets/discover_event_item.dart` | Pass event data to attendees widget |
| `lib/features/explore_events/browse_event/browse_event_page.dart` | Pass event data to attendees widget |
| `lib/features/my_events/event_detail/my_event_detail_page.dart` | Pass event data to attendees widget |
| `lib/features/notifications/notification.dart` | Fix badge clearing, add tap-to-detail for structured notifications |
| `lib/features/notifications/notification_detail_dialog.dart` | **NEW** — Detail dialog for ticket purchase/refund notifications |

## Verification

1. **DateTime**: Create event → verify 2 separate date pickers. Select today → verify time is ≥ now + 5 min. Select end → verify ≥ start + 15 min
2. **Ticket validation**: Try adding ticket without selecting USD/USDC → verify dialog appears
3. **Attendees**: Deploy functions → purchase tickets from 2 accounts → verify both users see "N attending" on event cards. Verify avatar circles look proper at small sizes
4. **Notifications**: Purchase ticket → verify organizer gets notification with detail. Tap notification → verify detail dialog shows buyer info, ticket count, price. Open notifications → verify badge disappears immediately
