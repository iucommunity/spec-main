# Display Attendee Count on Event Cards & Detail Pages

## Context

The user wants to show the number of attendees on event cards and event detail pages. The count is derived from ticket purchases (sum of `quantity` in `collectionGroup('tickets')`). The display format: up to 4 overlapping circular user avatars + "N attending" text. On detail pages, a "View All" button opens a bottom sheet listing all participants, each tappable to navigate to their profile. Hidden when 0 attendees.

---

## Approach

### Data Source

Ticket documents live at `users/{userId}/tickets/{ticketId}` and contain:
- `event.id` — the event this ticket belongs to
- `user_id` — the ticket purchaser
- `quantity` — number of tickets purchased (represents number of people attending)

Query patterns (already used in `ticket_sales_widget.dart`):
- **Total count**: `collectionGroup('tickets').where('event.id', ==, eventId).aggregate(sum('quantity'))`
- **First 4 attendees**: `collectionGroup('tickets').where('event.id', ==, eventId).limit(4).get()` → then fetch user docs for avatar/name

### Existing Components to Reuse

- `AvatarWidget` (`lib/common/widgets/avatar_widget.dart`) — circular avatar with image or initials fallback
- `UserModel.fromJson()` (`lib/core/models/user_model.dart`) — parse user docs
- Route `/browse_profile/:userId` — navigate to user profile
- `AppHelper.showPopup()` and `showModalBottomSheet` patterns for bottom sheet

---

## Changes

### 1. NEW: `lib/common/widgets/event_attendees_widget.dart`

A self-contained `StatefulWidget` that handles its own Firestore queries:

```dart
class EventAttendeesWidget extends StatefulWidget {
  final String eventId;
  final bool showViewAll; // true on detail pages, false on cards
  final double avatarRadius; // default 14 for cards, 16 for detail pages
}
```

**Behavior:**
- On `initState`, runs two parallel queries:
  1. Aggregate query for total attendee count (`sum('quantity')`)
  2. Limited query for first 4 ticket docs → extract `user_id`s → fetch user docs for `avatar_url` and `first_name`
- Renders `SizedBox.shrink()` while loading or if count == 0
- Renders a `Row` with:
  - Overlapping circular avatars (using `Stack` with offset `Positioned` children, each avatar using `AvatarWidget` with small radius)
  - Text: "N attending" in `AppColors.textSecondary`
  - If `showViewAll`: a chevron/arrow icon button on the right that opens the bottom sheet

**Overlapping avatar layout:**
```
[A1][A2 overlapping A1][A3 overlapping A2][A4 overlapping A3]  "12 attending"  [>]
```
Each avatar offset by `avatarRadius * 1.3` from the previous one.

### 2. NEW: `lib/common/widgets/attendees_bottom_sheet.dart`

A bottom sheet widget for viewing the full participant list:

```dart
class AttendeesBottomSheet extends StatefulWidget {
  final String eventId;
}
```

**Behavior:**
- Queries all ticket docs for the event: `collectionGroup('tickets').where('event.id', ==, eventId).get()`
- Deduplicates by `user_id` (same user may have multiple ticket purchases)
- Fetches user docs for each unique user_id
- Displays a scrollable list:
  - Header: "Attendees" title
  - Each row: `AvatarWidget` + "FirstName LastName", tappable → `context.push('/browse_profile/$userId')`
- Styled consistently with existing bottom sheets (glass background, rounded top corners)

### 3. MODIFY: `lib/common/widgets/full_image_event_widget.dart` — NearEvents cards

Add `EventAttendeesWidget(eventId: event.id)` at the bottom of the info overlay.

Currently the bottom `Positioned` column shows: name → date → venue.
Add the attendees widget after the venue row:
```dart
const SizedBox(height: 4),
EventAttendeesWidget(eventId: event.id, avatarRadius: 12),
```

### 4. MODIFY: `lib/features/explore_events/widgets/event_item.dart` — PopularEvents cards

Add `EventAttendeesWidget(eventId: event.id)` after the venue row (after line 155):
```dart
const SizedBox(height: 4),
EventAttendeesWidget(eventId: event.id, avatarRadius: 12),
```

### 5. MODIFY: `lib/features/explore_events/all_events/widgets/discover_event_item.dart` — Discover cards

Add `EventAttendeesWidget(eventId: widget.event.id)` in the content column, after the video row (after line 220):
```dart
EventAttendeesWidget(eventId: widget.event.id, avatarRadius: 12),
```

### 6. MODIFY: `lib/features/explore_events/browse_event/browse_event_page.dart` — BrowseEvent detail

Add attendees widget between the title (line 84) and the date/time block (line 86):
```dart
EventAttendeesWidget(
  eventId: widget.eventId,
  showViewAll: true,
  avatarRadius: 16,
),
```

### 7. MODIFY: `lib/features/my_events/event_detail/my_event_detail_page.dart` — MyEvent detail

Add attendees widget between the title (line 152) and the date/time block (line 154):
```dart
EventAttendeesWidget(
  eventId: widget.eventId,
  showViewAll: true,
  avatarRadius: 16,
),
```

---

## Files Summary

| File | Change |
|---|---|
| `lib/common/widgets/event_attendees_widget.dart` | **NEW** — Reusable overlapping avatars + count widget |
| `lib/common/widgets/attendees_bottom_sheet.dart` | **NEW** — Full attendee list bottom sheet |
| `lib/common/widgets/full_image_event_widget.dart` | Add attendees row to card |
| `lib/features/explore_events/widgets/event_item.dart` | Add attendees row to card |
| `lib/features/explore_events/all_events/widgets/discover_event_item.dart` | Add attendees row to card |
| `lib/features/explore_events/browse_event/browse_event_page.dart` | Add attendees widget under title |
| `lib/features/my_events/event_detail/my_event_detail_page.dart` | Add attendees widget under title |

## No Backend Changes Needed

- Ticket data already exists in Firestore at `users/{userId}/tickets/{ticketId}`
- `collectionGroup('tickets')` index already exists (used by `ticket_sales_widget.dart`)
- User profile data already available in `users/{userId}` collection

## Verification

1. Create an event and purchase tickets from multiple test accounts
2. Verify event cards show overlapping avatars + "N attending" text
3. Verify cards with 0 attendees show nothing (hidden)
4. Open event detail page → verify attendees row appears under title with "View All" button
5. Click "View All" → verify bottom sheet lists all unique attendees with avatars
6. Click an attendee → verify navigation to `/browse_profile/{userId}`
7. Verify legacy events with no tickets still render correctly (0 attendees = hidden)
