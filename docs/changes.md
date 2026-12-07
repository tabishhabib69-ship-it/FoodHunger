# Changes by section

Section numbers follow the task description. Code for sections 2, 3 and 5 to 11 was written
together and committed together, not one commit per section.

## 1. Video analysis
Not done; the video was not available. See `video_analysis.md`.

## 2. Bugs
- Maps: key from `--dart-define`, a friendly message instead of a broken map when there is none.
- Web geocoding uses the Google Geocoding API.
- The default map centre is never saved as someone's location.
- Comment dialog no longer calls `setState` after closing.
- Android and iOS permissions, app name RESERVE, new launcher icon.
- Urdu for every user-visible string; the chosen language is remembered.
- Back button works on screens opened directly by link.
- Cooked/expiry time rules (also checked in the database).
- Reporting asks for a reason. "My Donations" rows open the detail screen.

## 3. Missing features
Donation detail, edit, cancel and delete; profile with password change; forgot-password flow;
edit/delete for posts, comments and events; feedback list; tappable notifications; logout,
leave group and delete event. Push notifications were not added (setup is described in the README).

## 4. Responsive layout
Shared responsive helper, centred content, card grid, side rail on wide screens, text scale
capped at 1.3. Overflow tests for every screen except the call screen. Fixed one overflow
(Hungerspot in phone landscape).

## 5. Food photos
One `FoodCard` with a photo used in every food list; photos are resized before upload.

## 6. 10 km rule
The list shows only food within 10 km; `create_request` rejects anything farther in the database.

## 7. Donor review
Review screen with receiver details, rating, countdown, accept, and decline with a reason.

## 8. Chat and calls
Text, photo and voice messages in a private bucket, unread badge, WebRTC voice call with phone
dialer fallback. Phone numbers are shared only after a request is accepted.

## 9. Groups
Audience, public/private, area limit, owner/admin/member roles, join requests and invites,
all enforced in the database. The optional "stay in touch" feature was not built.

## 10. Live tracking
Receiver position, route and ETA (labelled as an estimate without a key), and "Received".

## 11. Events and community
Venue on a map, capacity, cancellation notices; only donors create events.

## Database (migrations 07 to 12)
07 privacy, notification links, food validation · 08 request rules and 10 km ·
09 live locations · 10 chat, media, call signalling · 11 groups · 12 events.
They are tested on a local PostgreSQL with stand-ins for Supabase parts, and are
**not yet applied to the live project**.
