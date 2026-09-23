# AI usage report

Required deliverable. Honest and specific beats impressive. AI use is expected and does
not count against you — unexplainable code does.

## Tools used

- **Claude Code** (agentic, in the Claude desktop app). It did most of the reading, probing, coding,
  testing and PR drafting under my direction.
- **Claude Code sub-agent workflows**, twice: an independent multi-lens review of task 2, and a design
  panel for tasks 3–5 that I stopped halfway (see below).
- **iOS Simulator**, through Claude Code, to check the UI refresh in light and dark mode.
- **GitHub CLI and GitHub Actions**: one issue per task, one PR per task (two for the larger ones), and
  CI running `flutter analyze` and `flutter test` on every PR.

## Division of labor

- **Ground rules (me):**
  - build context before writing any code;
  - one short issue per task and one PR per task, with no squash;
  - comments of 1–2 lines at most;
  - modern Dart;
  - tests for every fix.

  Claude Code merged nothing: its permission guard blocks merging without review, so I merged every PR
  after CI.
- **Toolchain (#7):** the AI noticed that the template's `pubspec.lock` pins exactly what Flutter 3.47.5
  ships, and I approved moving to it (Dart 3.13, so modern syntax is available). The same PR added CI.
- **Architecture:** I asked for a feature-first restructure. The AI argued against doing it now, because
  moving eight files would break every import, including any tests we can't see. I agreed, and the target
  layout is written down in `ARCHITECTURE.md` instead.
- **Task 1 (#1):** the AI traced the hold value end to end. It showed that the obvious suspect
  (`DockController.holdMinutes = 20`) was dead code and that the only real divergence was unparseable
  input being sent as `0`. I chose to fix the structure (one source of truth) and record the assumption
  rather than claim a root cause we couldn't prove.
- **Task 2 (#2):** the AI wrote the validator and its tests. It chose not to use a `digitsOnly`
  formatter, because that formatter would turn `1.5` into `15`. I merged it after CI.
- **Tasks 3–5 (#3, #4, #5):** the AI probed each bug with throwaway tests before touching code. It
  proposed the designs (per-dock in-flight guard, list decoupled from location, ref-counted stream), and
  I merged each PR after CI passed. The larger tasks were split into two PRs each (Dart and native;
  lifecycle and failures).
- **Task 6 and ARCHITECTURE.md (#16, #17):** the AI measured the old sort at about 4.2 ms per frame for
  600 docks and made the rebuild near-free. The document lists what we deliberately did not do.
- **UI (#20):** my request. It is style and layout only, with texts, keys and widget types unchanged. I
  had it checked on the iOS simulator, which caught two issues.

## Where AI was wrong

- **Wrong first diagnosis (task 4).** The AI's first hypothesis was "location permission denied →
  `load()` fails → no docks". Its own probe test disproved that: every location *error* still rendered
  the docks. Only a platform call that never answers left the list blank. The fix therefore covers that
  stall with a timeout, plus the missing runtime permission request on Android.
- **Tests weaker than they looked (task 2).** The independent review mutation-tested the change. A
  realistic regression, "an empty field sends the default hold", passed the whole suite, because the
  widget tests only covered out-of-range and non-numeric input. The same review measured the error
  message and found it cut off with an ellipsis at 200% text size. Both were fixed before the PR opened.
- **A merge instruction that lost a PR (task 5).** The AI stacked #14 on #13's branch and told me to
  merge both; it would retarget #14 afterwards. I merged them 26 seconds apart, so #14 landed in the side
  branch instead of `main`. The AI caught it by checking whether the commit was in `main`, and #15 landed
  the same commit. Since then, no stacked PRs.
- **Too much token spend.** A three-architect design panel was still in phase 1 after 12 minutes, and
  task 3, the first task it was meant to inform, was already done without it. I had it stopped. After
  that, every review was a local mutation script run in a scratch copy, for the cost of its output only.
- **Smaller slips, each caught by running the code:**
  - a test simulated app switching with `handleAppLifecycleStateChanged`, which skips the intermediate
    states, so `onResume` never fired; it now goes through the lifecycle platform channel, as Flutter's
    own tests do;
  - an `onError` handler in a test had the wrong return type;
  - the first Kotlin compile check failed on the AI's own classpath setup, not on the code.

## Prompts/approaches that worked

- **Probe first, then fix.** Throwaway tests printed what the untouched code actually did, so every
  diagnosis rests on output rather than on reading.
- **Red before green, checked for the reason.** Behavioural tests were run against the old code first
  and had to fail on the right assertion (for example "expected 1 request, got 2"). Where a test needed
  an API that didn't exist yet, a mutation check stood in.
- **Mutation checks per PR.** A short script breaks the fix one line at a time and expects a test to
  fail each time: 10/10 for task 3, 8/8 and 9/9 for the two task-5 PRs.
- **One rule stated upfront: "keep the public surface stable."** File paths, class names, constructors,
  widget keys and widget types stayed as they were, so tests written against the original API keep
  working. The suite grew from 5 to 59 tests.
