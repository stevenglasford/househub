# Work queue — next round

Ryan's list of 1 Sep 2026, each item checked against the working tree rather
than taken at face value. Where something already half exists, that is said,
because "build it" and "finish wiring it" are very different amounts of work
and the last round was mostly the latter.

Branch: `beta`. Rounds one and two arrived with PR #2 (`44371f5`); round three
— nine code commits plus the docs commits that describe them, from Ryan's
`feat/timers` — was merged into `beta` on 2026-12-03. It changes `web/` and the
docs, and `server/` only in its `npm test` line.

**All six are done.** What follows the sixth is a second round of work Ryan
asked for while testing, also done; then round three; then what is not ready,
most of it server work.

Line numbers in the six items are as surveyed on 1 Sep. The code has moved
since.

---

## 1. Settings is one long scroll ✅ *(done)*

**What is there.** `SettingsModal` (`web/src/App.jsx:7519`) is a flat column of
about fifteen `<Field>` rows: Household name, People, Archive, Displays, Home
Assistant, Devices, Cameras, AI, Two-way calendar sync, Extra row on Today,
Import, Staying signed in, Your data, Server (super admin), Account. Several of
those open panels that are themselves long — the weather block alone has
location, latitude, longitude and units.

**The shape of the fix.** Group into a handful of sections with the modal
holding one at a time. The grouping that falls out of the list is roughly:

- **Household** — name, people, display mode, per-person summary, sticky notes
- **Screens** — displays, the extra row on Today, "Up next" sources
- **Connections** — Home Assistant, devices, cameras, calendar sync, AI
- **Reminders** — chime, phone reminders
- **Account & data** — staying signed in, your data, import, archive, account
- **Server** — super admin only, and already conditional

**Built, and the problem was worse than a scroll.** There was *already* a tab
strip — People / Calendar sync / Weather / Voice / Home / Check-in — sitting
**underneath** the twenty flat fields. So half of Settings was tabbed, the other
half was not, and the tabs were below the scroll they were meant to be
navigating.

Now one nav at the top and one section at a time: **Household · Screens ·
Connections · Evening · Record · Account & data · Server** (the last only for a
super admin). Grouped by what somebody came in to change rather than by which
part of the code owns it — "Displays" and "Sticky notes on Today" are both about
what the screens show and were four hundred lines apart.

"Reset everything" now sits at the bottom of Account & data rather than under
every section: a button that wipes the household and follows you around is one
that eventually gets pressed.

A DOM test walks every section and asserts each pre-existing field is still
reachable, since the real risk in a restructure like this is silently dropping
one.

## 2. One history section in To-Dos ✅ *(done)*

> "merge the To-do history and the Chores history/log/archive from the settings
> into one reports or history section in the to-dos tab"

**What is there.** Two separate things, in two places:

- `HistoryModal` (`App.jsx:7024`) — reached from the To-Dos tab, covers
  completed chores and tasks over a 7-day-to-3-month window, with the per-person
  tally and the Report toggle built last round.
- `ArchivePanel` (`web/src/components/ArchivePanel.jsx:30`) — reached from
  **Settings → Archive**.

So the work is mostly moving `ArchivePanel` out of Settings and folding it in as
a third view alongside History and Report, then deleting the Settings row.

**That warning was right, so the panel was split rather than moved.**
`ArchivePanel` does two very different things: it shows the record, *and* it
holds the admin controls — turning archiving on, and the all-admins proposal
flow for turning it off, which permanently destroys the record.

- `ArchiveRecord` (the record, and reattribution) → **To-Dos → History →
  Archive**, as a third view beside History and Report.
- `ArchivePanel` (the controls) → **stays in Settings → Record**, and
  deliberately does not follow the record onto a tab a shared display can reach.
  A wall tablet in a hallway is not where "wipe the archive" should be one tap
  away.

**One bug found in the writing:** the view switch was going inside the tally
bar, which only renders when something was completed in the current window —
making Archive unreachable for exactly the household most likely to want the
older record. It is now outside it, and there is a test for that case.

## 3. Rename the Agenda tab ✅ *(done)*

> "Change the agenda tab to something more appropriate like 'relationship' or
> something like that"

**What is there.** `{ id: "agenda", label: "Agenda", Icon: MessageCircle }`
(`App.jsx:1684`). The tab holds three panes: **Topics** (things to talk about
tonight), **Status** (the happiness/connection/intimacy check-in and its graph),
and **Date jar**.

**On the name.** "Relationship" is accurate for this household and wrong for the
app: the README's whole pitch is that it was rebuilt "so it works for any
household of any shape", and three housemates sharing a flat will not open a
Relationship tab. Names worth weighing, all of which cover the same three panes:

- **Together** — works for partners and for housemates, and is the only one that
  reads naturally above "Topics / Status / Date jar"
- **Us** — shorter, warmer, same breadth
- **Check-in** — names the nightly ritual the tab is built around, and matches
  the vocabulary already used everywhere else in the code
- **Relationship** — most accurate for a couple, narrowest for everyone else

**Recommendation: "Together"**, with the label made a household setting if it
turns out people care. The tab id stays `agenda` either way — it is in display
scopes and saved layouts, and renaming the id would quietly break both.

**Built as "Together".** Three user-facing strings, not one: the tab
(`App.jsx:1684`), the display-scope list (`DisplaysPanel.jsx:36`) and the date
jar's pointer back to it (`SecondBlock.jsx:159`). Renaming only the tab would
have left the household reading two names for one place. Say the word and it
becomes "Us", "Check-in" or "Relationship" — it is a one-line change now.

## 4. Who added it, in Lists ✅ *(done)*

> "In the lists tab, mark or make the ability, to mark who made or started the
> list or added an item. If they're logged in then just log it automatically, if
> they are on a display, then it should prompt for who's entering it."

**What is there.** `lists: []` is `{ id, title, icon, color, items[], createdOn,
updatedOn }` (`web/src/lib/document.js:118`) — no `personId` on a list and none
on an item. `web/src/lib/lists.js` has the full item API (`createList`,
`addItem`, `editItem`, …), all of which take an `at` already, so there is a
natural place to add a `by`.

**The pattern to copy, not reinvent.** This is exactly the problem chore
attribution solved last round, and the answer should match it:

- A signed-in member's entry is a first-person claim — attribute it silently
  from the session, and mark it locked the way `completion.js` does.
- A display has no signed-in person, which is why it must ask. `CreditPicker`
  (`App.jsx`) is already the control for precisely this question and is already
  used from display surfaces.
- A display's entry should be **correctable** and a member's own should not,
  for the same reasons set out in `completion.js:154`.

**Built, copying chore attribution's rules exactly** rather than inventing a
second meaning for "who". `lib/lists.js` gained `attribute()`, `canReattribute()`,
`reattributed()` and `attributeItem()`; lists and items each carry a `by`.

- A signed-in member is recorded silently from the session and **locked** — a
  first-person claim nothing anonymous rewrites.
- A display **asks once**, then remembers for the visit. A picker between every
  item is a control people route around by tapping whoever is first, which
  produces worse data than asking nothing. The memory is component state, so
  leaving the tab forgets it and the next person is asked rather than inheriting
  the last one's name.
- A display's entry stays **correctable**; tapping the name opens the picker.
  A member's own does not, and refuses loudly rather than silently.
- Entries predating this have no `by` and stay that way — "we do not know",
  not a guess.

## 5. Dates under the status graph ✅ *(done)*

> "make it so that the 'agenda' has dates associated with the history on the
> bottom of the graph so we can tell what day was what"

**What is there.** `StatusGraph` (`App.jsx:3610`) plots one series per person
over a 7/30/90-day window. It reserves `PAD.b = 20` at the bottom of the SVG and
then draws nothing in it — the x-axis is entirely unlabelled, so the shape is
readable and *when* is not.

**Built.** `axisTicks(todayKey, days)` in `web/src/lib/status.js`, drawn into
the reserved band by `StatusGraph`. Density is chosen by window, because the
tick count that reads well across a week is a smear across three months:

- **a week** — every day, by weekday: "Wed", "Thu"
- **a month** — roughly every five days, by date: "12 Aug"
- **longer** — the first of each month: "Jun", "Jul", "Aug"

Today is always labelled and never doubled up with a neighbouring tick. Six
tests in `web/test/status.test.js` cover the densities, the ordering and the
no-overlap rule.

## 6. What is new on the calendar ✅ *(done)*

> "I want to be able to see what are new items that have been added to the
> calendar somehow that can be specific to the calendar and the person viewing"

**The hard half is "new to whom".** "Added recently" is a property of the event;
"new to me" is a property of the *reader*, and the app currently stores nothing
per-reader. Two candidate designs:

- **Seen markers.** Each person gets `seenCalendar: { <personId>: epochMs }` in
  the document; anything created after their marker is new to them, and opening
  the tab moves it. Cheap, and genuinely per-person.
- **Added-at only.** Show a dot on anything created in the last N days. Much
  less work, and identical for everybody looking at it — which is exactly the
  distinction Ryan asked for, so this is the weaker option.

**Built the first.** Two details it needed:

- A display has no signed-in person, so it has no marker. It should show
  household-wide recency rather than nothing, or the wall display's dots would
  never clear.
- Subscribed events already carry `feedId` and rejoin to a calendar's person and
  colour (`web/src/lib/feed-events.js`). A per-calendar filter for "new" should
  reuse that join rather than growing a second one — the last round's note about
  `feedId` vs `calendarId` applies here exactly.

**What it needed that did not exist:** neither kind of event recorded *when it
was added*. Hub events now stamp `addedAt` on creation only — stamping on edit
would make "new" mean "touched", and a fixed typo would reappear as news.
Subscribed events get it from the feed's `CREATED`, falling back to `DTSTAMP`
(`server/src/services/ics.js`, plus `icsInstant()`).

An event with no `addedAt` is **never** new. Everything written before this has
none, and treating those as new would light the whole calendar up on the day it
ships — which teaches people to ignore the marker before it has been useful
once.

`seenCalendar` merges per person in `mergeDocuments`, so two people looking on
two devices at the same moment cannot overwrite each other's mark. The mark
moves 2.5s after opening the Calendar tab, so the dots are seen rather than
cleared on the way in. 9 tests in `web/test/new-events.test.js`, 4 more in the
server's `ics.test.js`.

---

## Voice, and where the wake word should live

Open question from Ryan, kept out of the numbered list because it is a design
decision rather than a task. See the notes in `web/src/components/TimersPanel.jsx`
for what is currently built (push-to-talk, using the browser's own speech
recognition — which on desktop Chrome means Google's servers, as the note there
says).

The short version: **Home Assistant is the right place for a wake word, and the
encryption is what makes it awkward.** HA already does local wake-word detection
and speech-to-text on the household's own hardware, HouseHub already talks to
one HA per household over its REST API, and `conversation` is already a known
domain in the bridge (`server/src/services/homeassistant.js:125`).

The catch is that the HouseHub server cannot write a timer. It holds ciphertext
and no key, by design — so a command arriving from HA has to reach a browser
that is signed in before it can become anything. That is a real design problem
with real options, and it should be settled before any of it is built.

**Settled in round two:** the display subscribes to the household's Home
Assistant directly, and the HouseHub server is not in the path —
`docs/VOICE.md`. Round three put tasks and Siri on the same route, so they wait
on the same server work.

---

# Round two — asked for while testing, 1–2 Sep

### Kitchen timers
Named, multiple, shared across every screen, with an alarm. No timer state is a
flag: everything derives from two absolute timestamps, so a wall tablet that was
asleep computes the same answer as the phone that watched the countdown.
Silencing writes to the document, so one tap quiets the house. `lib/timers.js`,
`lib/timer-voice.js`, `components/TimersPanel.jsx`.

### The iPad was silent
Reminders chimed on a laptop and not on the wall tablet. iOS routes Web Audio
through the *ringer* channel, so the mute switch killed it; a laptop has no such
switch, which is why identical code behaved differently and the test button
reported success on the machine that was not broken.

The chime is now rendered to a WAV (`lib/chime-wav.js`) and played through one
`<audio>` element whose source is swapped — not an optimisation, but how the
permission works: iOS grants playback to an *element* played inside a gesture,
and the grant survives a later `src` change. The oscillator path stays as the
fallback. **Unverified on real hardware.**

### Custom alert sounds
Not recordings. The document is re-encrypted and re-uploaded on every change, so
audio stored in it would be re-sent every time somebody ticked a chore. Instead:
**speech** (the screen says the reminder's name — "Bins out", which beats any
beep from another room) and **six tones**, each a handful of numbers.
`lib/alert-sounds.js`. An unrecognised value falls back to a real sound, never
to silence.

### Chores: pause, per-occurrence moves, and real intervals
- **Pause**, with an annual option for seasonal chores. A paused chore is not
  due *and owes nothing* — and the owed chain stops at a pause rather than
  reaching through it, so a mower paused for winter does not wake in April with
  November's backlog. Paused chores get their own section in To-Dos with a
  one-tap Resume.
- **Every other week**, and **monthly on a chosen weekday** (1st/last Monday),
  counted in whole weeks so a late completion cannot drift the weekday.
- **Per-person days for any chore** — the rotation gating is gone.
- **Move one occurrence** to another day, leaving the schedule alone.
- **How often it actually comes round**, median-led because one fortnight away
  drags a mean somewhere useless. Answers the cat-feeder question, and says when
  the schedule and reality disagree. `lib/chore-intervals.js`.

### Four attribution bugs, one root
Reported as "I can't change who did it".

1. Tasks recorded **no doer at all** — the name on the row was the assignee, and
   the picker was hard-coded off because there was nothing to edit. Tasks now
   carry the same completion record chores do, written from all three places a
   task can be ticked.
2. `markCompleted` locked **unconditionally**. Locking exists so a statement
   somebody made *about themselves* stands — but an actor with no `personId`
   has no self to make one about. Sessions not linked to a person had their
   ticks locked, credited to someone else, and correctable by nobody. Not
   sandbox-only: a real unlinked member hit the identical path.
3. `canReattribute` required `!locked` **and** an enumerated byType that
   excluded `user`, so the flag and the list could disagree — and did, once an
   unlocked `user` record could exist.
4. `choreState` set `active: dueToday` whenever a mark existed, so an overdue
   chore completed *under today* dropped off the screen entirely rather than
   moving to the done group.

### The sandbox can be reached from away
Built as a self-contained page and published as an Artifact, with a **Ryan /
Kitchen wall** switch in the SANDBOX badge — the mode toggle was `__hub.display()`,
a console call, so display mode could not be tried from a phone at all.

---

## The one thing not ready ✅ *(now built)*

**Wake-word voice needed a server endpoint that did not exist yet.** It exists
now — `docs/VOICE.md` Part 2 describes what was built: migration `014_ha_voice`,
`GET /voice` on the member and display routers, the per-display grant, and the
Settings UI.

Worth recording how long it hid. `loadVoiceLink()` resolves to null on *any*
failure, which is right for a household on an older server and is also perfect
camouflage: the client called a route that was not there and the only symptom
was a microphone that never appeared. `wiring.test.js` exists to catch exactly
this and did not, because it only read paths written as literals at the call
site and `loadVoiceLink()` picks its path into a variable first. That test now
follows a variable to its declaration; run against the commit before the fix, it
names both missing routes.

The Home Assistant side — Assist pipeline, satellites, sentence and intent YAML
— was **written but untested** when this was filed. It has since been run
against a real instance, which turned up a broken template (`trigger_sentence`
does not exist, so every stop phrase lost its verb). See the note at the end of
`docs/VOICE.md` Part 1. A satellite microphone is still untested.

---

# Round three — merged into `beta` 2026-12-03 (from Ryan's `feat/timers`)

Cameras from Home Assistant on Today, tasks by voice, and a way in from Siri.
The fixes from review before release are their own commits. Oldest first:

- `ff2b9cb` — Today's Cameras row reads Home Assistant's cameras, and the
  CamWatch panel in Settings folds to one line unless CamWatch is connected.
- `c84319b` — "Add a task …" at the microphone adds a task for today, for
  somebody if a name is said, with an Undo.
- `1a3c5c2` — Home Assistant can send a task or a timer as separate fields,
  which is what a Siri Shortcut needs, and every screen that hears one command
  writes the same row.
- `b4d6c10` — `npm test` runs on Node 22 as well as Node 20, in `server/` and
  `web/`.
- `b8d2991` — Fixes to the camera row: CamWatch cameras stay beside Home
  Assistant's, Hide and the household's own names apply, and a choice of
  cameras never widens to all of them.
- `dd8cede` — Fixes to voice tasks: "for Sam to …" assigns, a trailing name
  assigns but stays in the title, one row per command rather than per
  automation run, and "add … to Sam's to-do list".
- `75f6a55` — Fixes from a second review: "set a timer for 20 minutes to do
  homework" works again, as it does on `beta`; a name at the front needs "to"
  after it; the camera list is re-read every 30 seconds; the Lights & devices
  row respects Hide too; the picker gets **Show all**.
- `8d449dc` — Settings → Evening's Siri grocery panel, which pointed at a route
  only the old server had, now says what voice can actually do here.

### Done, and needing nothing from the server

**Cameras on Today.** Settings → Screens → Extra row on Today → Cameras, with
an optional choice of which; choosing none means all. Home Assistant cameras
come from the devices view the Home tab already uses, so only entities chosen in
the Home Assistant panel are there — and until anything is chosen that means
every entity Home Assistant has (HOME-ASSISTANT.md, step 4) — under the
household's own names, and
anything set to Hide in Devices stays off. CamWatch cameras come from CamWatch
when it is connected. Either source can be missing without emptying the row.
The row shows up to six, re-reads the list every 30 seconds and the stills
every 4.

A choice is taken literally. If none of it is available the row says "The
cameras chosen for this row are not available right now." and the picker says
"None of the chosen ones are available — tap to choose again", rather than
quietly showing every camera on the screen in the hall. **Show all** is there
whenever something is chosen and there is anything to choose from; with nothing
to choose from at all, the picker says only "No cameras yet…". CamWatch cameras are marked "(CamWatch)" in the picker
only when both sources have some. A wall display needs **Home** ticked under
"What it may show" to show any cameras, Home Assistant's or CamWatch's, and says "No cameras to show on
this screen." when it has none.

**The Lights & devices row** reads the devices view too, so hidden lights
neither show on Today nor can be switched from it. The old behaviour — hidden
lights on Today, and switchable from it — is what is live on `beta`; this
branch fixes it.

**CamWatch in Settings → Connections** shows as "CamWatch cameras" when CamWatch
is connected. Otherwise it is one line — "Cameras come from Home Assistant.
Using a separate CamWatch system instead? Connect it here ›" — that opens it.
There is no separate Cameras entry any more.

**Tasks by voice, at the screen.** The microphone in the timer bar now takes
tasks as well as timers. Nothing becomes a task without "task" or "to-do" in
the sentence, so ordinary talk near a screen stays ordinary talk. What the
parser makes of the phrasings that matter, checked against it:

- "add a task to ring the plumber" — "Ring the plumber", for nobody yet
- "add a task for Sam to ring the plumber" — "Ring the plumber", Sam's. A name
  at the front needs "to", or a comma or colon, after it and is never a possessive, so "add a task
  for sam ring the plumber" stays whole — "For sam ring the plumber", for
  nobody — as do "for Sam and Alex to …" and "for Sam's birthday …"
- "add a task to ring the plumber for Sam" — Sam's, and the title keeps "for
  Sam", because "buy flowers for mum" has the same shape. The last "for" is the
  one read: "add a task to pay for swimming for Sam" is Sam's
- "… for me" is whoever is signed in on that screen, which on a shared display
  is nobody; "… for anyone" is nobody, and not part of the title
- "… tomorrow" or "… for tomorrow" dates it tomorrow; otherwise it is today, so
  it shows on Today
- "… and give it to Sam" and "… assign it to Sam" assign, and are cut from the
  title along with the "and"
- "add clear the gutters to Sam's to-do list" — "Clear the gutters", Sam's
- a name that matches nobody stays in the title and the task is unassigned

The title loses a leading "to" and trailing punctuation, gets a capital first
letter, and stops at 120 characters. A toast — "Added task Ring the plumber ·
Sam", or "· nobody yet" — carries an Undo for ten seconds.

The order is task first; then, unless the sentence starts with add, put,
create, make or new (after an optional "hey hub", "please", "can you" and the
like), the stop parser; then the timer parser. A sentence that starts by adding
and mentions a task but makes nothing says "Couldn’t tell what the task was"
instead. On `beta`, which has no task parser, "add a task to clear the gutters"
is read as a stop command and silences a running timer.

**The relay, client half — written and unit-tested, but inert.** It does
nothing in any deployment until the server work under "What is not ready"
lands: `loadVoiceLink()` gets a 404 today, and the CSP would refuse the socket
anyway. Voice tasks at the screen are likewise tested only with the suite's
stand-in recogniser, never a real one. `lib/ha-voice.js` takes a sentence (`text`,
`command` or `transcript`), or a task as fields (`task`, `person`, `when`), or a
timer as fields (`timer`, `label`; a bare number is seconds), with an optional
`display` or `target` naming one screen. Fields win over text. A relayed row's
id is `ha-<kind>-<context id>-<hash of the command>`, so every screen that hears
one command writes the same row, and a screen that finds the row already there
shows no toast. `web/test/ha-voice.test.js` (16 tests) covers the subscription
and `relayKey`, `web/test/task-voice.test.js` (19) the sentence grammar and
`taskFromFields`, and one test in `web/test/settings-persistence.test.js` merges
a relayed task written by two screens to one row. `handleRelayed()` in
`TimersPanel.jsx` has no test at all: neither its task branch nor its timer
branch, nor the skip that shows no toast for a row already written.

### Accepted: the same command twice in one run is one row

Home Assistant gives every event from one automation or script run the same
context id, and the command is folded in so that two different commands stay
two. The cost is that an identical command fired twice in one run is created
once. Accepted for this round.

### Found while checking, not fixed here

All three were already so on `beta`.

- **`parseDuration` misreads decimals, and "and a half" after a number.**
  "1.5 minutes" gives five minutes (the dot splits it into "1" and "5
  minutes"), "1.0 minutes" nothing at all, "two and a half minutes" one
  minute, and "1 hour 30" — the example
  the New timer box offers, and repeats in its error — one hour. By voice the
  stray number becomes the label: "set a timer for 1.5 minutes" is a
  five-minute timer called "1". `web/src/lib/timer-voice.js` is unchanged from
  `beta`.
- **A display that may not change things fails quietly.** Without "Let people
  tick things off on it", a display shows what it was told to add, toast and
  all, then the save is refused ("This display can show things but not change
  them.") and the only sign is the header's **Offline** badge. True of any
  change there, a timer started by hand included, and it matters for voice:
  such a display cannot save anything it hears.
- **CamWatch alerts, recordings and faces appear on no screen.** The CamWatch
  panel's "What to surface" switches save, and the server has the routes, but
  nothing in `web/src` calls `cameraAlerts` or `cameraStreamUrl`, and there is
  no client code for recordings or faces at all. Docs should say the server
  supports them and no screen shows them yet.

---

## What is not ready

**Everything that reaches HouseHub through Home Assistant is blocked on the
server** — wake-word voice from satellites, and since round three, tasks and
timers from Siri too. Earlier this section said nothing else depended on the
endpoint; that stopped being true with round three. The client half is
written, and its libraries are tested (`lib/ha-voice.js`, 16 tests;
`lib/task-voice.js`, 19) though `handleRelayed()` in the timer bar is not, and
`loadVoiceLink()` resolves to null when the request fails, 404 included, so
until then those commands do nothing rather than error. The microphone on the
screen itself depends on none of it.

### On Steven — all four before one relayed command works

1. **The endpoint.** `GET /api/households/:id/home/voice` and
   `GET /api/display/home/voice` do not exist. What they return, how the token
   is stored and who may have it are in `docs/VOICE.md`, Part 2.
2. **The Content-Security-Policy.** `connect-src`
   (`server/src/middleware/security.js:60–64`) is `'self'`, Open-Meteo and
   `PUSH_HOSTS`. A household's Home Assistant is none of those, so the browser
   will refuse the WebSocket even once the endpoint hands out an address.
   `PUSH_HOSTS` cannot carry it as it stands: it is set by the operator, read at
   boot, refuses wildcards, and drops anything that is not `https://` unless the
   host is `localhost` or `127.*` (`security.js:35–57`), so a `wss://` address
   on the household's network would be dropped. Nor does an `https://` entry
   for the same host stand in for it: in headless Chrome 158, with
   `connect-src 'self' https://ha.example.test:8123`, a
   `new WebSocket("wss://ha.example.test:8123/api/websocket")` is refused as a
   `connect-src` violation, and with a `wss://` entry it is not. Safari on
   iPadOS, the browser that matters here, was not checked. Underneath that, the
   policy is per server and Home Assistant addresses are per household. The
   options, none free:
   - **An operator list** like `PUSH_HOSTS` that accepts `wss://`. Simple, and
     right for a server with one household. On a shared server every entry is
     one more place injected script could send key material, from every
     household's page, not only the one whose Home Assistant it is.
   - **A policy per household**, built from the stored address. The header
     would have to depend on who is asking for a page that is otherwise the
     same file for everyone, and a member can belong to more than one
     household. It would also let a household widen the policy by typing an
     address, which the comment on `PUSH_HOSTS` rules out.
   - **`wss:` for everyone.** Ruled out: one word, and it gives up `connect-src`
     as a guard on WebSockets entirely. docs/VOICE.md's table of the options,
     including the ruled-out ones, is the one to work from.

   A design decision, not a line to add, and worth settling before the
   endpoint ships.
3. **`wss://`, with a certificate the iPad trusts.** HouseHub is served over
   HTTPS, so a `ws://` connection is blocked as mixed content — and
   production's CSP also sets `upgrade-insecure-requests` (`security.js:87`).
   The address handed out has to be `https://` (or `wss://`), which `wsUrlFor()`
   turns into or keeps as `wss://`, on a certificate the iPad accepts. A self-signed one will not do
   unless the iPad has been told to trust it.
4. **The Voice settings screens.** The token field, the on/off switch, and a
   per-display "listens for voice" — none of them exist. Worth having "listens
   for voice" require "Let people tick things off on it", for the reason above.

### On Ryan — his Home Assistant and his iPad

- **The Home Assistant half**, `docs/VOICE.md` Part 1: Assist pipeline,
  satellites, and the `househub_voice` event. Plus a `HouseHub Voice` user with
  Local access only, whose token goes in once Steven's settings screen exists,
  and Home Assistant reachable over `https://` with a certificate the iPad
  trusts. The sentence YAML has to forward every phrasing that should reach
  HouseHub, tasks as well as timers.
- **Two Siri Shortcuts**, which go through Home Assistant rather than straight
  to HouseHub. "Hey Siri, set a timer" always starts Apple's own timer, so each
  needs a name Siri does not already answer to — for the task one, nothing
  close to what Siri does with Reminders. The names are the ones in
  `docs/VOICE.md` §5:
  - **House task** — Ask for Input (text) "What's the task?", then Choose from
    Menu "Who's it for?" with the household's names and "Decide later", then the
    Home Assistant Companion app's Shortcuts action that fires an event:
    `househub_voice` with `task` and `person`. That action's exact label has
    not been checked here.
  - **Kitchen timer** — the same event with `timer` sent as text, "12 minutes".
    Whole minutes only: a bare number means seconds, "1.5 minutes" comes out
    as five, and "1.0 minutes" as nothing (above).

  Nothing comes back to the Shortcut. It cannot tell whether any screen heard
  it, and Home Assistant does not hold events for a screen that is not
  listening: with no HouseHub screen open and connected, the command is lost.
- **The microphone on the wall iPad**, which Ryan says is not there. Not
  diagnosed. The button appears only where the browser provides
  `SpeechRecognition` or `webkitSpeechRecognition`; the likely reason is that
  the iPad runs HouseHub as a home-screen web app or in a kiosk browser. The
  card "The microphone on Today", near the bottom of Settings → Evening, below
  the check-in and reminder settings and above "Siri and Home Assistant", says whether the browser it is open in offers
  speech recognition, so opening HouseHub in Safari itself on the same iPad and
  comparing would settle it.
- **The Cameras row against his real cameras**: the household's names, Hide,
  and a camera hidden in Settings leaving a running tablet within 30 seconds.

### Unresolved: is there a Home Assistant on the development machine?

As committed in `44371f5`, this file and that commit's message said there is
one and the YAML was never run against it, while `docs/VOICE.md` said there is
none. `docs/VOICE.md` now says only that the YAML is not tested, and nothing in
the repo settles which was right. The part that matters is not in dispute: the
YAML has never been run against any Home Assistant.

## What has not been verified on real hardware

Everything here passes tests and builds — the web suite is at 410 — and the
sandbox has been used for the chore and attribution work. Not confirmed on real
hardware:

- the iPad chime fix, and speech synthesis on iPadOS (round two)
- the Cameras row against a real Home Assistant; the sandbox's two cameras are
  drawn
- the microphone on the wall iPad, which so far is not there at all
- voice tasks through a real browser's speech recognition, rather than the test
  suite's stand-in
- the Siri Shortcuts, which have not been built
- the Home Assistant YAML, which has never been run
