# Mastermind HRMS — 1.6.1 (build 42)

## For the Play Console "What's new" box

Keep it under 500 characters. This fits:

```
New Mastermind look and app icon.

Attendance: tap any record to see the full detail — clock in and out, hours,
location and overtime — and jump straight to that person's other records.

Recruitment: View Profile now opens the candidate, their interviews and their
documents.

Admin: edit a user, reset a password or deactivate a login from the app.

Notifications now open in full. Fixes to the dashboard photo and the jobs list.
```

## What is actually in this build

Since the last shipped build (1.5.4+34).

### New branding
- The new MASTERMIND wordmark in the header, on login and in the sidebar.
- The launcher icon is the COMPLETE lockup. Build 41 shipped a monogram — the
  swoosh and star over the M — which the brand owner rejected on sight. The
  full logo is back, at 92% of the icon width, which is as large as a 4.41:1
  shape can be drawn in a square.
- The Android adaptive layer was being shrunk twice: 66% in the artwork and
  another 16% inset in ic_launcher.xml left the logo sitting small inside the
  circle. It is drawn at 65% of the icon now, which is exactly the safe zone.
- The header logo is bounded by width as well as height — the new mark is 40%
  wider than the old one at the same height and was pushing page titles off
  small screens.

### Attendance
- Any record opens. Clock in and out, hours worked, overtime logged, where the
  person was and whether that was checked against a work site.
- From a record, an admin or manager can narrow the list to that person while
  keeping the month and status filters.
- "Away from site" and "not verified" are shown as different things, because
  they are: one is about the person, the other about the handset.

### Recruitment
- View Profile opens a candidate: contact details, score, notes, every
  interview with its feedback, and their documents.
- Documents open through the authenticated client, so a CV can be read on a
  phone for the first time.

### Admin
- Edit a user, reset a login password, deactivate or reactivate an account.
  These three menu items existed and did nothing at all.

### Notifications
- Tapping one opens it in full with its timestamp, and an Open button where
  the notice points somewhere.

### Fixes
- The dashboard shows the signed-in person's photograph. It drew initials only,
  so a picture appeared on the profile screen and nowhere else.
- The jobs list no longer overlaps itself on a phone, and shows a readable
  closing date instead of a raw timestamp.
- Appraisals: an admin now gets the same actions the browser gives them. The
  MD could score an appraisal on the web and had no buttons at all on mobile.

## Before you upload

- **Version code 42.** 41 was uploaded and installed, so this must be higher.
- **Signed with the upload key** at `android/mastermind-release.jks`, alias
  `mastermind`.
- **minSdk 24, namespace com.mastermind.consultants.hrms** — unchanged.
- The server changes this release depends on are already live.

## Known, and not in this build

Eighteen screens still have no drill-down: a payslip row cannot be opened,
both client screens are dead ends, and the supervisor and account-manager
screens list without opening. None of it is a regression — none of it has ever
worked on mobile — but it is the next piece of work.

## The icon, for the record

The lockup is 4.41:1 and an icon is 1:1. Filling the full width uses about 39%
of the height; the rest is white. At a 60pt home-screen icon the letters land
around 4.4pt tall — readable in the Play listing at 512px, a shape rather than
a word on a handset.

That is a property of those two proportions, not a cropping error, and the
only thing that changes it is a lockup drawn closer to square.
`docs/ICON_SPEC.md` has the dimensions and the safe zone for whoever draws it.
