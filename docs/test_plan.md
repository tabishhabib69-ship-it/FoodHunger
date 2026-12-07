# Two-account test plan

Before starting: apply migrations 07 to 12, add the redirect URLs (README section 1), and for
maps pass `MAPS_API_KEY`. Use two devices, or a normal and a private browser window:
**D** = donor account, **R** = receiver account. Mark each row pass or fail.

| # | Area | Steps | Expected |
|---|---|---|---|
| 1 | Post with photo | D: set Hungerspot, post food with a photo | Appears with the photo in D's lists |
| 2 | Time rules | D: cooked time in the future; expiry before cooked | Clear error, nothing saved |
| 3 | Visible within 10 km | R: spot about 3 km from D, open Receive | Donation listed with distance |
| 4 | Out of range | R: move spot more than 10 km away | Not listed; opening it directly shows "Too far" and cannot request |
| 5 | Decline | R requests; D declines with a reason | R is told, with the reason; food available again |
| 6 | Timeout | R requests; D does nothing for 120 s | Request expires, R is told, food available again |
| 7 | Accept | R requests; D accepts | R moves on to confirm location; phone numbers now visible |
| 8 | Chat | Both send text, a photo and a voice note | Delivered live, playable, unread badge clears |
| 9 | Call | D calls R, R answers; then decline once; then no answer | Audio both ways; "declined"; "No answer" after 35 s |
| 10 | Live map | R confirms location and moves | D sees R move, route and ETA update |
| 11 | Received | R presses Received | Status Received on both; tracking stops |
| 12 | Feedback | Both leave a rating | Shows under Feedback & ratings |
| 13 | Cancel | New donation, accept, D cancels | Reason required; R is told |
| 14 | Groups | D creates a private, receivers-only group; R asks to join; D approves, promotes, removes | Rules hold at each step; non-members cannot read the chat |
| 15 | Group area | Group limited to a small area; try joining from outside | Rejected with a clear message |
| 16 | Events | D creates with venue and capacity 1; R registers; second receiver tries; D cancels | Second is refused as full; R is notified of the cancellation |
| 17 | Community | Post, like, comment, edit, delete, report with reason | Counts update; report appears for the admin |
| 18 | Password reset | "Forgot password", open the email link | New password screen opens; new password works |
| 19 | Notifications | Tap each kind | Opens the matching screen |
| 20 | Urdu | Switch to اردو, restart the app | Stays Urdu, right to left, no English left |
| 21 | Screen sizes | Browser widths 360, 412, 600, 768, 1024, 1440; phone rotated | Nothing cut off or overlapping |
