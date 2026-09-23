# Bike Share — dock reservations

Welcome! This is a small, realistic Flutter codebase — not a puzzle. Treat it like day one on a real
project: read it, run it, improve it.

**Time budget: ~3 hours (recommended, not enforced).** We'd rather see 3 focused hours than a polished
weekend. Stop when the budget is spent and write down what you'd do next.

## First — get your own copy

This repository is a template, and it's shared with everyone invited to this challenge — your
access to it is read-only, so don't work in it directly.

1. Click **Use this template** → **Create a new repository**.
2. Choose **your own account** as the owner, and set the visibility to **Private**.
3. Clone your new repository and work there.

Use the template button rather than **Fork**: a fork stays linked to this repository, and your
work belongs in a repo that's yours alone.

## The scenario

The city bike-share scheme lets riders reserve a dock before they arrive, so they know there will be
somewhere to leave the bike. A rider opens the app, sees the docks with space, picks one, and holds it
for a number of minutes. A dock has a hard capacity — reserving past it is the thing the system must
never do.

Two screens share one `DockController`: a list of docks with space, and a detail screen with the
reservation form. The station controllers push dock state changes over a stream, so both screens stay
current without polling. The rider's position comes from the platform over a method channel, and is
what orders the list by distance.

It works, and it launched with one depot of about 40 docks. It is about to cover the whole city:
several hundred docks, riders on mobile data in the street, and app switching mid-reservation. Nobody
has been back to the code since launch.

## Getting started

```
flutter pub get
flutter analyze     # must be clean
flutter test        # widget + unit tests, no device needed
```

Everything runs in the headless test harness — **no emulator or simulator is needed at any point**.
`test/fakes.dart` stands in for both the API and the platform channel, so no test touches the network
or a device.

`native/` holds the Swift and Kotlin sides of the location channel. There is no Xcode project or
Gradle build in this checkout and `flutter test` never compiles them — but they are part of this
codebase and they are in scope. If you change them, commit the change like any other; it is reviewed
as a diff. See `native/README.md`.

Worth reading first: `lib/config.dart` (three constants, and only one of them is used) and
`lib/state/dock_controller.dart`.

## Running this submission

**Toolchain:** Flutter **3.47.5** (Dart 3.13). The template's `pubspec.lock` pins exactly what that
release ships, and `pubspec.yaml` now requires it (with fvm: `fvm install 3.47.5`). CI runs
`pub get --enforce-lockfile`, `analyze` and `test` on every pull request.

```
flutter pub get
flutter analyze
flutter test
```

**Trying the app (optional).** This checkout has no platform folders, and the real API URL comes from a
`--dart-define`. To click through the app on in-memory data, generate the platform folders locally
(git ignores them), then run the demo entry point on a simulator, an emulator or Chrome:

```
flutter create --platforms=ios,android,web --empty .
git checkout -- pubspec.lock    # flutter create rewrites the lockfile
flutter run -t demo/main.dart
```

`demo/main.dart` uses `test/fakes.dart`: 40 docks, reservations with a short delay, and a pushed update
every few seconds. The data is in memory, so a refresh brings back the original list. To point the app
at a real backend, run `flutter run --dart-define=BIKESHARE_API_BASE_URL=https://…`; location also
needs the native wiring described in `native/README.md`.

What changed and why: one issue and one pull request per task, `ARCHITECTURE.md` for the decisions,
and `AI-USAGE.md` for how AI was used.

<img width="330" height="717" alt="Simulator Screenshot - iPhone 17 Pro Max Foodly - 2026-09-23 at 21 29 31" src="https://github.com/user-attachments/assets/3e7a967e-153b-4f6c-8a69-3eb7861fdcac" />

## Your tasks

Tiers marked **[required]** are expected for this role. Others are **[optional]** — attempt only inside
the time budget; a thoughtful writeup beats rushed extra code.

### Tier 1 — Core **[required]**
1. **Bug report:** "The reservation form says it will hold the dock for 15 minutes, but riders are
   losing their dock after 20." Find the root cause, fix it, and add a test that would have caught it.
2. **Feature:** the hold-duration field accepts anything. It must be a whole number of minutes inside
   the range `lib/config.dart` already declares, and a bad value should be refused with a message
   rather than sent.

### Tier 2 — Investigate & harden **[required]**
3. Support have a handful of reports of a dock being reserved twice, with the second reservation
   failing oddly. It happens to riders on slow connections. Investigate and fix.
4. **Bug report:** "On Android the app shows no docks at all — even standing next to a full station.
   On iPhone it's fine." Support have reproduced it on a fresh install. Find the cause and fix it.
5. Review the codebase as if you inherited it: fix what a careful Flutter engineer would not ship. Pay
   attention to what happens when a screen is closed while something is still in flight.

### Tier 3 — Production readiness **[optional]**
6. Make the list work for several hundred docks — the render and the work done per frame.
7. Write `ARCHITECTURE.md`: your decisions, trade-offs, and **what you deliberately did NOT do and
   why**.

### Tier 4 — Design memo **[optional]**
8. `DESIGN-MEMO.md` (1-2 pages, no code): how this app should evolve — offline behaviour, how state
   should be shared as more screens arrive, what you would test and how without a device farm, and what
   you would refuse to build.

## About your copy of this challenge

Please keep your work private: leave the repository you created private, don't publish your solution,
and don't pass the template link on to anyone else. Questions about the task are always welcome — just
ask your recruiter contact.

## AI tools — expected

Use whatever AI assistance you normally would (Copilot, Claude Code, Cursor, ChatGPT…). We evaluate how
well you *direct* these tools, not whether you avoid them. Fill in **`AI-USAGE.md`** (template included)
— it is a required deliverable. In the follow-up conversation you'll walk us through your decisions, so
make sure you can explain everything you submit.

## Submitting

- [x] Work directly in your copy with **incremental commits** (they're part of the
      evaluation — don't squash).
- [x] `flutter analyze` is clean and `flutter test` passes
- [x] `AI-USAGE.md` completed
- [x] `ARCHITECTURE.md` added if you attempted Tier 3
- [x] Push to the private repo you created from the template.
- [x] **Add the GitHub account named in your invitation email as a collaborator** on that repo
      (Settings → Collaborators → Add people). Your repo is private and entirely yours, so we
      cannot see it until you do — without this step your submission doesn't reach us.
- [x] Notify your recruiter contact when done.

Questions about ambiguous requirements? Make a reasonable assumption and record it in your notes —
judgment under ambiguity is part of the exercise.

## Before you go — 30 seconds of feedback

`FEEDBACK.md` in this repo asks two questions: would you recommend this challenge, and what
shaped that answer. It's optional, it is **not read by whoever evaluates your submission**,
and it's excluded from the assessment in code — it goes to the people who design these
challenges. Fill it in and commit it with the rest of your work.
