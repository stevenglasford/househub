# Voice commands: the screen, satellite microphones and Siri

There are three ways to tell HouseHub something out loud, and all three are
acted on by the screen itself, in the same code:

- **The microphone in the timer bar.** Tap it and speak. Only where the
  browser offers speech recognition.
- **Satellite microphones** around the house, through Home Assistant's Assist.
- **Siri**, through a Shortcut that hands the words to Home Assistant.

Speaking to a screen only works if you are standing at it. Satellite
microphones fix that, and they move the problem: the audio arrives at Home
Assistant, and the display that has to act on it is a browser in another room
that heard nothing. Siri has the same shape — the words arrive on a phone, not
on the wall.

**Where this stands**

| Path | Today |
|---|---|
| Microphone in the timer bar | Works where the browser has speech recognition. Ryan's wall iPad shows none — see [The microphone on the screen](#the-microphone-on-the-screen). |
| Satellites and Siri | The screen's half is written and on `feat/timers`. It does nothing yet: the server endpoint it asks for does not exist, and three more things stand in the way. All four are in Part 2. |

**How it fits together**

```
  satellite mic ──┐
   (any room)     │
                  ├──> Home Assistant ──> each listening screen ──> your document
  Siri Shortcut ──┘    on your own          over a WebSocket the       encrypted
   (a phone)           network              screen opens itself        as always
```

**The HouseHub server is deliberately not in that path.** It holds ciphertext
and no key; a transcript relayed through it would be your household's own words,
in the clear, on the one machine the entire design exists to keep them off. So
the screen subscribes to Home Assistant directly and encrypts the task or timer
itself.

Be exact about what that buys. The words never pass through this server. They
are **not** end-to-end encrypted: inside your Home Assistant they are plain
text, in the event and in Home Assistant's own history unless you exclude it
(Part 1, step 4). That is your hardware on your network, which is the point,
but it is a different guarantee from the document's. Siri hears its words
first, so Apple handles them as it handles any Siri request.

---

## The microphone on the screen

The microphone button sits in the timer bar under the tabs, on every tab, and is
drawn only where the browser provides `window.SpeechRecognition` or
`window.webkitSpeechRecognition`. Offering a button that cannot work is worse
than offering none. **Settings → Evening** says which case you are in: its "The
microphone on Today" block begins either "This browser offers speech
recognition…" or "This browser does not offer speech recognition…".

The browser does the recognition, and some browsers do it on their maker's
servers — desktop Chrome sends the audio to Google. That is why it is
push-to-talk rather than always listening, and why what it heard is shown on the
screen.

**Ryan's wall iPad shows no microphone.** The cause has not been verified. The
likely one is that HouseHub runs there as a home-screen web app or inside a
kiosk app, where the speech API is not offered. The quick check is to open
HouseHub in Safari itself on that iPad and look at Settings → Evening. The
satellite and Siri paths do not depend on it either way.

---

## What a command can say

One grammar serves the microphone, a sentence relayed from Home Assistant, and a
Shortcut that sends a sentence. (A Shortcut that sends separate fields skips the
grammar — see [The event](#the-event-househub-listens-for).) A sentence is tried
in this order:

1. **A task.** Needs the word "task" or "to-do" ("todo", "to do").
2. **Stop a timer** — unless the sentence starts by adding something: "add",
   "put", "create", "make" or "new", optionally after "hey hub", "please",
   "can you" and the like. The stop check is loose on purpose, and "add a task
   to clear the gutters" contains "clear"; a sentence that starts by adding is
   never a stop command.
3. **Start a timer.** Needs a length.
4. If it started by adding, mentions a task or to-do, and none of the above
   came of it, the screen says **"Couldn’t tell what the task was. Try “add a
   task to …”."** rather than a silence that reads as "done". Anything else that
   matched nothing does nothing.

### Tasks

Nothing becomes a task without "task" or "to-do" in the sentence, so "ring the
plumber" said near a listening screen is not one. Every row below was run
through `parseTaskCommand` with a household whose only person is Sam, and the
last one through the whole order above:

| Said | Title | For | Dated |
|---|---|---|---|
| add a task to ring the plumber | Ring the plumber | nobody | today |
| hey hub, please add a task to ring the plumber | Ring the plumber | nobody | today |
| add a task for Sam to ring the plumber | Ring the plumber | Sam | today |
| add a task for Sam to ring the plumber tomorrow | Ring the plumber | Sam | tomorrow |
| add a task ring the plumber for Sam | Ring the plumber for Sam | Sam | today |
| add a task to pay for swimming for Sam | Pay for swimming for Sam | Sam | today |
| add a task to ring the plumber and give it to Sam | Ring the plumber | Sam | today |
| add a task to ring the plumber assign it to Sam | Ring the plumber | Sam | today |
| add a task to ring the plumber for me | Ring the plumber | whoever is signed in on that screen; nobody on a shared display | today |
| add a task to ring the plumber for anyone | Ring the plumber | nobody | today |
| add a task to ring the plumber tomorrow | Ring the plumber | nobody | tomorrow |
| add a task for tomorrow to ring the plumber | Ring the plumber | nobody | tomorrow |
| add a task tomorrow to ring the plumber | Tomorrow to ring the plumber | nobody | today |
| add a task to ring the plumber tomorrow morning | Ring the plumber tomorrow morning | nobody | today |
| add a task ring the plumber tomorrow for Sam | Ring the plumber for sam | Sam | tomorrow |
| add ring the plumber to sam's to-do list | Ring the plumber | Sam | today |
| add ring the plumber to bob's to-do list | Ring the plumber | nobody — no Bob, and "bob's" is dropped | today |
| add ring the plumber to my to-do list | Ring the plumber | nobody — "my" does not assign | today |
| add ring the plumber to the to-do list tomorrow | Ring the plumber | nobody | tomorrow |
| new to-do: book the MOT | Book the MOT | nobody | today |
| add a task to buy flowers for mum | Buy flowers for mum | nobody — no Mum in the household | today |
| add a task for sam ring the plumber | For sam ring the plumber | nobody | today |
| add a task for Sam and Alex to tidy the garage | For Sam and Alex to tidy the garage | nobody | today |
| add a task for Sam's birthday buy a cake | For Sam's birthday buy a cake | nobody | today |
| add turn off the tap to the to-do pile | *no task: "Couldn’t tell what the task was…"* | | |

The rules behind it:

- **A name at the front** ("for Sam to …") assigns the task and is taken out
  of the title, but only when "to" follows the name — or a colon or comma, from a
  keyboard — and never as a possessive. Otherwise "for Sam and Alex to …" would
  lose half its words and "for Sam's birthday …" would go to Sam, so those stay
  whole and unassigned.
- **A name at the end** ("… for Sam") assigns the task **and stays in the
  title**. "Ring the plumber for Sam" and "buy flowers for mum" have the same
  shape and opposite meanings; on the wrong person it is still the right task,
  and the confirmation says who it went to. The **last** "for" is the one read,
  so "pay for swimming for Sam" is about Sam.
- **"for me"** means the person linked to the account signed in on that
  screen: nobody on a shared display, or for an account not linked to anybody.
  **"for anyone"** (or anybody, everyone, nobody, whoever, us, later …) means
  unassigned. Both are taken out of the title.
- **"… and give it to Sam"** and **"… assign it to Sam"** assign and are cut
  from the title, "and" included.
- **The day goes at the end.** There, "tomorrow", "for tomorrow", "due
  tomorrow" or "by tomorrow" dates it tomorrow, and "today" or "tonight" dates
  it today. Only the other endings above may come after it ("… tomorrow for
  Sam", "… tomorrow please"); anything else leaves the day in the title, so
  "ring the plumber tomorrow morning" is dated today. At the front only "for
  tomorrow to …" works (or "for tomorrow:" typed): "add a task tomorrow to ring
  the plumber" is the task "Tomorrow to ring the plumber", dated today. With no
  day said it is dated today, because an undated task never appears on Today,
  and a voice command whose result is invisible reads as one that failed.
- **The to-do list form** is "add" or "put", the task, "to"/"on"/"onto", then
  "the", "my", "our" or a name with "'s", then "to-do list" (or "task list"),
  followed by nothing or only by "please", "today", "tonight", "tomorrow", or
  "for", "due" or "by" and one or two words. Anything else after "list" means it
  was not a to-do list. "add to the to-do list: …" works too.
- **A name that matches nobody** stays in the title and the task is
  unassigned, for somebody to claim in the app. So does a first name that two
  people share. The exception is the to-do list form: there an unknown "Bob's
  to-do list" (or a first name two people share) is dropped without a trace,
  and the task is simply unassigned.
- **The title.** The opening is removed ("add a task", and a "to", "called",
  "named", "saying" or "that says" straight after it), as are the parts above
  that are cut. Then leading and trailing spaces, commas, colons and dashes go,
  as do a trailing "please" and trailing . ! ?. The first letter is
  capitalised and the title is cut at 120 characters. Other capitals are kept
  as they were typed or recognised when the title's words were said next to
  each other; when they were not — a "for Sam" after "to-do list", or "… tomorrow
  for Sam" — or when the sentence had a curly apostrophe or quotation marks, the
  title is lowercased apart from its first letter: "Ring the plumber for sam".

When a task is added the screen shows **"Added task Ring the plumber · Sam"**
(or "· nobody yet") with **Undo**, for 10 seconds. A misheard timer runs out on
its own; a misheard task sits on the list until somebody deletes it, which is
what the Undo is for.

### Timers and stopping

| Said | Does |
|---|---|
| set a timer for ten minutes for the pasta | a 10-minute timer called "pasta" |
| set a timer for 20 minutes to do homework | a 20-minute timer called "do homework" — mentions "to do" and is still a timer, as on beta |
| set a timer for 10 minutes to turn off the oven | a 10-minute timer — a sentence that starts with "set" or "start" is never read as a stop command, whatever "off" or "clear" it contains (on beta this one silenced the running timer and started nothing) |
| stop the pasta timer · cancel the pasta timer · silence the pasta | silences the pasta timer |
| stop all timers | silences all of them |
| stop the timer | silences the one ringing, or else the first one running |

A stop command is a sentence with stop, cancel, dismiss, silence, quiet, off or
clear in it that does not start by adding, setting or starting something. One
whose name matches no timer falls back the same way, so "stop the music" said at
the screen's microphone silences a timer if one is running. That was already so
on beta. Through a satellite, the Home Assistant sentences in Part 1 forward
stop sentences that end in "timer", and every "set a timer …" / "timer …"
sentence word for word; a forwarded "stop the oven timer" with no oven timer
falls back as it would at the screen.

---

## The event HouseHub listens for

Every listening screen holds a WebSocket straight to the household's Home
Assistant and subscribes to one event type, `househub_voice`. Its data can carry
a sentence, or the command already split into fields:

| Field | What HouseHub does with it |
|---|---|
| `text` (or `command`, or `transcript`) | A sentence, read exactly as if it had been said at the screen. The first non-empty one of the three is used. |
| `task` | A task title, taken without the grammar: spaces collapsed and trimmed, a leading "to " removed, trailing . ! ? removed, first letter capitalised, the rest as sent, at most 120 characters. "for Sam" inside it is just words. |
| `person` | With `task`. A full name or a first name, any case; a first name only counts when one person has it. "later", "decide later", "anyone", "anybody", "everyone", "everybody", "whoever", "nobody", "no one", "none", "skip", "unassigned" or blank leave it unassigned. A name that matches nobody still makes the task, unassigned. There is no "me" here: a Shortcut does not know whose phone it is. |
| `when` | With `task`. `today`, `tonight` or `tomorrow`, any case. Anything else, or nothing, is today. |
| `timer` | A length. Either a duration phrase as text — `"10 minutes"`, `"1 hour 30 minutes"`, `"5:30"` — or a bare number, which is **seconds**: `600` and `"600"` are ten minutes, `10` is ten seconds. |
| `label` | With `timer`. The timer's name; optional. |
| `display` (or `target`) | Optional. The name of one screen, as it appears in **Settings → Screens → Displays**, matched ignoring case. Leave it out and every listening screen acts. A browser signed in as a member has no display name, so it ignores targeted events. If both are set, `display` is used. |

Fields win: a non-blank `task` is used first, then a non-blank `timer`, and only
then the sentence — so a `timer` that cannot be read does nothing, whatever the
sentence says. An event with none of them is ignored.

### One row per command

An untargeted event reaches every listening screen — the wall tablet and a phone
with HouseHub open both hear it, and each would add the task. So a relayed
command gets the same row id on every screen:
`ha-<kind>-<Home Assistant context id>-<hash of the command>`, where kind is
`task`, `timer` or `cmd` (a sentence) and the hash covers the sentence and every
field above.

- **The same command heard by several screens is one row.** They all write the
  same id; the document merge keeps one, and a screen that finds it already
  written skips it and shows no confirmation.
- **Different commands in one automation or script run are separate rows.** Home
  Assistant gives every event in one run the same context id; the hash tells them
  apart.
- **An identical command fired twice in one run is created once.** From a
  screen's side that is indistinguishable from one command heard twice. Accepted.

"for me" in a relayed sentence is resolved by each screen for itself. When two
screens save at once, the one that saves second keeps its own version, so which
answer sticks is not predictable. Through a satellite or Siri, say the name.

### Nothing is queued

Home Assistant hands an event to whoever is subscribed at that moment and keeps
nothing for later. **With no screen open and connected, the command is lost, and
the sender hears nothing different** — the satellite still answers, the
Shortcut still finishes. A screen whose connection dropped retries after two
seconds, backing off to a minute, and misses whatever was said in the gap. A
screen whose token Home Assistant rejects stops trying until it is reloaded.

### A display that cannot change things

A display only saves the document if **"Let people tick things off on it"** was
ticked when it was proposed in Settings → Screens → Displays (its entry in the
list then reads "· can tick things off"). The label undersells it: the document
is saved whole, so that one box is what lets a display save a new task or timer
too.

Without it, a display that hears a command acts on its own screen: the task
(with its confirmation and Undo) or the timer appears there. Then the save is
refused ("This display can show things but not change them.", in the browser
console only) and the header shows **Offline**, whose tooltip reads "Can't
reach the server — changes are only on this device until it reconnects". The
server was reachable all along and the change will never be saved. Because the
screen now holds an unsaved change, it also stops picking up anybody else's
changes until it is reloaded — which throws away what it heard. A timer started
by hand on such a display does the same; that part is not new.

So voice belongs only on displays that may change things. Part 2 says how the
server should hold that line.

---

## What this costs, said plainly

The display needs a Home Assistant token, and **Home Assistant has no scoped
tokens** — any token can control anything that instance can control. That is a
house-controlling credential sitting in a browser on a screen anybody can walk
up to.

Two mitigations, both worth doing:

1. **A second Home Assistant user, just for this.** `docs/HOME-ASSISTANT.md`
   already has you make a `HouseHub` user; make a `HouseHub Voice` one the same
   way, with **Local access only** on, and let displays have only that token. It
   is not a permission boundary — Home Assistant does not offer one — but it is
   a name in the logbook and one switch to cut off.
2. **Per display, off by default.** A screen that does not need to hear anything
   should not hold a token at all.

If that trade is not one you want to make, the push-to-talk microphone in the
timer bar needs none of this and works today wherever the browser offers speech
recognition. It just requires you to be standing at the screen.

---

# Part 1 — what Ryan sets up in Home Assistant

None of this exists on your instance yet. It is all Home Assistant's own
plumbing; HouseHub needs none of it installed and only listens at the end. And
none of it reaches a HouseHub screen until Steven has built Part 2.

## 1. The Assist pipeline

**Settings → Voice assistants → Add assistant.** A pipeline is three pieces, and
for this to stay local all three must be local:

| Piece | Add-on | Why |
|---|---|---|
| Speech-to-text | **Whisper** (`faster-whisper`) | turns the audio into text on your hardware |
| Text-to-speech | **Piper** | only needed if you want it to answer aloud |
| Wake word | **openWakeWord** | so "hey jarvis" is detected locally and only what follows is processed |

All three install from **Settings → Add-ons → Add-on Store** and then appear as
Wyoming integrations. Pick them in the pipeline you just created.

> If you use the cloud speech-to-text option instead, your kitchen audio goes to
> a third party. That is a normal Home Assistant choice and an odd one to make
> in this particular app.

## 2. The satellites

Any of these work; they all speak Wyoming to Home Assistant:

- **Home Assistant Voice Preview Edition** — the official puck. On-device wake
  word (microWakeWord), and by far the least work.
- **ESP32-S3-BOX / M5Stack Atom Echo** — cheap, flashed with ESPHome's voice
  assistant component.
- **A Raspberry Pi with a decent mic**, running `wyoming-satellite`.

Put one wherever you would want to say "set a timer" — the kitchen at minimum.

## 3. An https address for Home Assistant

HouseHub is served over HTTPS, and a page served over HTTPS may not open a plain
`ws://` connection: the browser blocks it as mixed content, without asking. So
every screen that listens has to reach Home Assistant at an **`https://`**
address — HouseHub turns that into `wss://` itself — with a certificate the
screen **already trusts**. A WebSocket cannot stop to ask about a certificate
warning; it just fails. A self-signed certificate on `192.168.1.50` will not do
unless the iPad has been set up to trust it.

The address in **Settings → Connections → Home Assistant** is the one the
server uses, and that panel's example is `http://192.168.1.50:8123`. That is
fine for the server and will not work for a screen. Whether voice gets an
address of its own is one of the decisions in Part 2.

## 4. Fire the event HouseHub listens for

HouseHub listens for one Home Assistant event, `househub_voice`. Everything else
is Home Assistant's business.

Use wildcard sentences, so the whole phrase reaches HouseHub intact rather than
being parsed into slots — HouseHub already has a parser for kitchen phrasing and
two of them would only drift apart. Each intent below rebuilds its sentence from
its wildcard, so what HouseHub receives does not depend on the script being able
to see the original sentence. (An earlier version of this page leaned on a
`trigger_sentence` variable that intent scripts may not have; its fallback
turned "stop the pasta" into "set a timer the pasta", which does nothing.)

`config/custom_sentences/en/househub.yaml`:

Each intent writes its own verb into the event text, and that is load-bearing
rather than decoration: `intent_script` renders its templates with **only the
slots** in scope, so nothing holds the sentence that was actually said (see the
note after the table below).

```yaml
language: en
intents:
  HouseHubTimer:
    data:
      - sentences:
          - "(set|start) a timer {phrase}"
          - "timer {phrase}"
  HouseHubStop:
    data:
      - sentences:
          - "(stop|cancel|silence) {phrase} timer[s]"
  HouseHubTask:
    data:
      - sentences:
          - "add a task {task}"
lists:
  phrase:
    wildcard: true
  task:
    wildcard: true
```

`configuration.yaml`:

```yaml
intent_script:
  HouseHubTimer:
    action:
      - event: househub_voice
        event_data:
          text: "set a timer {{ phrase }}"
          # Optional: name the one screen that should act, exactly as it is
          # named in HouseHub (case does not matter). Leave it out and every
          # listening screen acts, which is what you want with one wall tablet.
          # display: "Kitchen wall"
    speech:
      text: "Sent."
  HouseHubStop:
    action:
      - event: househub_voice
        event_data:
          text: "stop {{ phrase }} timer"
    speech:
      text: "Sent."
  HouseHubTask:
    action:
      - event: househub_voice
        event_data:
          text: "add a task {{ task }}"
    speech:
      text: "Sent."
```

"Sent", not "Done": Home Assistant cannot know whether any screen was listening.

What reaches HouseHub, each forwarded sentence run through HouseHub's own
parsers:

| You say | `text` HouseHub receives | Result |
|---|---|---|
| set a timer for ten minutes for the pasta | set a timer for ten minutes for the pasta | 10-minute timer, "pasta" |
| start a timer for 5 minutes | set a timer for 5 minutes | 5-minute timer |
| timer ten minutes | set a timer ten minutes | 10-minute timer |
| stop the pasta timer | stop the pasta timer | silences the pasta timer |
| cancel the pasta timer | stop the pasta timer | silences the pasta timer |
| stop the timer | stop the timer | silences the one ringing, or else the first one running |
| stop all timers | stop all timer | silences all of them |
| add a task to ring the plumber for Sam | add a task to ring the plumber for Sam | "Ring the plumber for Sam", for Sam, today |
| add a task for Sam to ring the plumber tomorrow | add a task for Sam to ring the plumber tomorrow | "Ring the plumber", for Sam, tomorrow |

Only those shapes are forwarded. The to-do list form ("add … to Sam's to-do
list"), "new to-do: …" and stop sentences without "timer" work at the screen's
microphone but are not caught by these sentences. Home Assistant also has
timer and to-do sentences of its own; if one of the sentences above never shows
up as an event, Home Assistant matching its own intent instead is the first
thing to suspect.

Restart Home Assistant, then check it with **Developer tools → Events → Listen
to events → `househub_voice`** and say the phrase at a satellite. If the event
shows up with your words in `text`, Home Assistant's half is done.

> **Why each intent spells out its own verb.** `intent_script` renders its
> templates with **only the slots** in scope — there is no variable holding the
> sentence that was said. An earlier draft used
> `text: "{{ trigger_sentence | default('set a timer ' ~ phrase) }}"`; there is no
> `trigger_sentence`, so the default fired every time and "cancel the pasta
> timer" reached HouseHub as "set a timer the pasta timer", which
> `parseStopCommand` rejects. The timer never stopped and nothing was logged.
> That was found by running the config against Home Assistant 2026.8.1 (which
> also confirmed `custom_sentences/en/` is the directory it reads). The
> separate-intent layout above avoids the problem by construction, but has not
> itself been run on a live instance or a real satellite yet.
>
> If a phrase does not come through as expected, check what
> `Developer tools → Events` shows in `event_data`; the HouseHub side reads
> `text`, `command` or `transcript`, whichever is present.

**Optional: keep the words out of Home Assistant's history.** Fired events are
recorded like any other. To leave these out, add to `configuration.yaml` (merge
it into a `recorder:` block if you already have one):

```yaml
recorder:
  exclude:
    event_types:
      - househub_voice
```

> Written against Home Assistant's current custom-sentence and intent-script
> syntax and **not tested on your instance**. If a wildcard does not come
> through as expected, the thing to check is what `Developer tools → Events`
> actually shows in `event_data`; the HouseHub side reads `text`, `command` or
> `transcript`, whichever is present.

**Trying it before Part 2 exists.** The sandbox can stand in for the missing
endpoint: `npm run dev:sandbox` in `web/`, open the sandbox page, and in the
browser console run

```js
__hub.voice("http://<your Home Assistant>:8123", "<the HouseHub Voice token>")
```

It reloads and subscribes. The sandbox runs on localhost under Vite, outside the
server's security policy, so a plain `http://` address works there; it proves
Home Assistant's half and HouseHub's parsing, not the https and policy parts.
Also untested against a real Home Assistant.

## 5. Siri

**"Hey Siri, set a timer" always starts Apple's own timer**, so a Shortcut has
to be called something Siri does not already do: "Kitchen timer", say. Give the
task Shortcut a name of its own for the same reason — "House task", say, rather
than anything close to what Siri does with Reminders.

A Shortcut reaches HouseHub through the **Home Assistant Companion app**, which
adds actions to Shortcuts; one of them fires a Home Assistant event. Use that
one, with event type `househub_voice` and the event data below. Its exact name
in the Shortcuts action list, and whether it takes the data as JSON text or as a
dictionary, could not be checked when this was written; use whichever it
offers, with these keys. The phone has to be able to reach Home Assistant at
that moment, like any Companion app action.

**"House task"** — a task, and who it is for:

1. **Ask for Input**, Text: "What's the task?"
2. **Choose from Menu**: "Who's it for?" — one option per person, spelt as in
   HouseHub, plus **"Decide later"**. In each option put a Text action holding
   that name, so the menu's result is the name.
3. Fire the event with:

   ```json
   { "task": "<answer to 1>", "person": "<result of 2>" }
   ```

   Add `"when": "tomorrow"` for a task for tomorrow — a second menu, if you want
   to be asked.

**"Kitchen timer"** — a timer:

1. **Ask for Input**, Number: "How many minutes?" Keep it to whole numbers —
   turn decimals off if the action offers it. HouseHub's duration parser
   misreads decimals today: "1.5 minutes" comes out as **five** minutes, and
   "1.0 minutes" as nothing at all.
2. **Text**: `<answer to 1> minutes`.
3. Optionally **Ask for Input**, Text: "What's it for?"
4. Fire the event with:

   ```json
   { "timer": "<the Text from 2>", "label": "<answer to 3>" }
   ```

Send the timer as **text with "minutes" on the end**. A bare number is read as
seconds, so `10` would be a ten-second timer.

Nothing comes back to the sender: the Shortcut finishes the same whether a
screen acted or none was listening. If it says anything at the end, make it
"Sent", not "Done". Neither Shortcut has been tried on a phone.

## 6. Turn it on for a screen

The settings for it — where the `HouseHub Voice` token goes, the switch that
turns voice on, and which displays listen — are in Settings → Home Assistant →
Voice and on each screen in Settings → Displays (Part 2). Until voice is on and
a screen is given it, no screen connects, whatever Home Assistant does.

When it works, the timer bar shows a small microphone (its tooltip: "Listening
for voice commands from Home Assistant") **only while the screen is actually
subscribed**. That is separate from the push-to-talk button, and appears whether
or not the browser has speech recognition. A screen that claims to be listening
when Home Assistant is unreachable is worse than one that says nothing, because
you stop checking.

---

# Part 2 — the server half ✅ *(built)*

**This is now implemented.** It was the one thing the timers branch shipped
without, and for a while the client called `/home/voice` on a server that had no
such route — `loadVoiceLink()` swallows every error, so wake-word voice was
simply always absent and nothing said why.

What exists now, as specified below:

- `server/src/db/migrations/014_ha_voice.sql` — `voice_token_enc` and
  `voice_enabled` on `household_home_assistant`, `voice_enabled` on `displays`
- `server/src/routes/home.js` — `GET /voice` on both the member and display
  routers, rate-limited and audited, with authorisation decided before
  configuration is consulted
- `server/src/routes/displays.js` — the per-display grant, off by default
- `HomeAssistantPanel.jsx` — the Voice block; `DisplaysPanel.jsx` — give and
  take away voice per screen

The client half was already done:

All in `web/`:

- `src/lib/ha-voice.js` — `connectVoice()` opens the WebSocket, does Home
  Assistant's auth handshake, subscribes to `househub_voice`, drops events
  targeted at another screen, and passes on sentences and field events with the
  event's context id. It reconnects with a backoff (two seconds, growing to a
  minute) and stops for good on a rejected token rather than filling Home
  Assistant's log. `wsUrlFor()` turns `https://` into `wss://`; `relayKey()`
  makes the shared row id.
- `src/api.js` — `loadVoiceLink()` asks the member or display path below and
  **resolves to null on any failure, a 404 included**, so a server without the
  endpoint simply has no relayed voice rather than an error.
- `src/components/TimersPanel.jsx` — `useSatelliteVoice()` connects only when
  the link has a `url`, a `token` and `enabled` is not `false`, uses the
  display's name for targeting, and shows the listening microphone only while
  subscribed. `handleRelayed()` takes fields first (task, then timer), and
  otherwise runs the sentence through the same handler as the screen's own
  microphone, with the row ids described above.
- `src/lib/task-voice.js` — the task grammar (`parseTaskCommand`) and the field
  reader (`taskFromFields`).
- `src/dev/mock-session.js` — `__hub.voice(url, token)` stands in for the
  endpoint in the sandbox.

Tests, none of which touch a network:

- `test/ha-voice.test.js` — 16 tests: the handshake, targeting, field events,
  reconnecting, and the row keys.
- `test/task-voice.test.js` — 19 tests: the sentence grammar and
  `taskFromFields`.
- `test/settings-persistence.test.js` — one relayed task written by two screens
  merges to one row.
- `test/timers-ui.test.js` — the timer bar's own microphone end to end, with a
  stand-in recogniser (skips without jsdom and the esbuild binary).

**Not tested:** `handleRelayed()` itself — neither its task branch nor its
timer branch (seconds versus a phrase) is exercised through the timer bar — nor
`useSatelliteVoice()` or `loadVoiceLink()`. None of it has run against a real
Home Assistant.

## The endpoint

One endpoint, in two mountings (members and displays), matching how
`server/src/routes/home.js` already splits `memberRouter` and `displayRouter`
(mounted at `server/src/index.js:84` and `:89`):

```
GET /api/households/:householdId/home/voice
GET /api/display/home/voice

200 { "url": "https://ha.home.example:8123", "token": "...", "enabled": true }
404 when the household has not connected Home Assistant or has voice off
```

Neither route exists today, so `loadVoiceLink()` gets a 404, resolves to null,
and satellite and Siri commands do nothing on any screen.

**Storage.** `household_home_assistant` already holds `url_enc` and `token_enc`
sealed with `crypto/seal.js`. This wants two more columns rather than reusing
the existing token:

- `voice_token_enc` — the `HouseHub Voice` user's token, sealed the same way
- `voice_enabled` — boolean, default false

Keeping it separate is the point. The existing token is the one that operates
the house from the server; handing that to every wall display would widen its
blast radius considerably for no gain. The same may go for the address: the
`url` returned must be one a screen can reach over `https://` (blocker 2), and
the one the server uses often is not.

**Authorisation.** Follow the shape already set out at the top of `home.js`:
decide authorisation before configuration is consulted, so "you may not" never
degrades into "Home Assistant is not set up".

- A member of the household: allowed when `voice_enabled`.
- A display: allowed when `voice_enabled` **and** that display has been granted
  voice — worth a per-display capability alongside the existing control domains,
  since the whole mitigation above rests on it being off by default. Grant it
  only to displays that may change things (`can_write`, "Let people tick things
  off on it"): a display without it cannot save what it hears, shows Offline,
  and stops picking up other screens' changes until reloaded (see [A display
  that cannot change things](#a-display-that-cannot-change-things)).
- Rate-limit it, and `audit()` each issuance. A token leaving the server should
  be a line in the log, the same as unlocking something would be.

**What it must not do.** It must not accept a transcript, and it must not proxy
one. The moment the server has an endpoint that takes spoken text, it has an
endpoint that takes household content in the clear — and the reason this design
routes around the server is that it should never have one.

## Three more things that block it

The endpoint alone is not enough. Each of these stops a screen connecting even
once it exists.

### 1. The Content-Security-Policy does not allow the connection

`server/src/middleware/security.js:60–64` builds `connect-src` from `'self'`,
the two Open-Meteo hosts (unless `WEATHER_PROXY` is set) and `PUSH_HOSTS`, and
line 80 applies it. A WebSocket to a household's Home Assistant is none of
those, so the browser refuses it before it leaves the screen. The entry that
would allow it is the `wss://` origin itself, since that is the scheme the
socket uses.

`PUSH_HOSTS` cannot be borrowed as it stands. It is parsed once at boot
(lines 35–57), refuses wildcards (line 42), and refuses anything that is not
`https:` (line 48) — except `localhost` and `127.*` addresses, which it accepts
whatever the scheme, plain `http:` included. Any other `wss://` entry is ignored
with "ignoring non-https PUSH_HOSTS entry".

The deeper problem is that the policy is built **per server**, while Home
Assistant addresses are **per household**. That is a design decision, not a
patch:

| Option | Cost |
|---|---|
| **An operator allowlist** like `PUSH_HOSTS`, but for exact `wss://` origins | Set by whoever runs the server and read at boot, so each household's address is an edit and a restart. On a shared server every listed host is open to every household's pages — one more place injected script could post key material, which is exactly the cost lines 29–33 warn about. Fits a server that serves one household. |
| **A policy per household**, built from the household's own (server-readable) Home Assistant address | The policy belongs to the page, and the page loads before anyone signs in or picks a household, so the app would have to be served differently per household. It also lets a household widen its own `connect-src` by editing an address, which lines 25–27 say a household must not be able to do. |
| A bare `wss:` scheme source | Any WebSocket host anywhere. Undoes the directive's point. Not an option. |
| Proxying the socket through the HouseHub origin, so `'self'` covers it | The words would then pass through the server — the one thing the design rules out. Not an option. |

### 2. Home Assistant has to be `wss://`

HouseHub is served over HTTPS, so a `ws://` connection is blocked as mixed
content, and in production with an `https://` `PUBLIC_URL` the policy also sets
`upgrade-insecure-requests` (`security.js:87`). `wsUrlFor()` maps `https://` to
`wss://` and `http://` to `ws://`, so the `url` the endpoint returns must be
`https://` (or `wss://`), with a certificate every listening screen already
trusts. The address the server uses — the Home Assistant panel's own example is
`http://192.168.1.50:8123` — usually will not do. This also bears on the
allowlist above: it has to name the same `wss://` origin.

### 3. The voice settings screens are not built

Nothing in Settings sets any of this up yet. It needs:

- a field for the `HouseHub Voice` token, and the switch that turns voice on —
  beside the rest of Home Assistant in **Settings → Connections → Home
  Assistant** (`web/src/components/HomeAssistantPanel.jsx`), plus a screen
  address if that is how blocker 2 is settled;
- per display, whether it listens for voice — beside "What it may switch" in
  **Settings → Screens → Displays** (`web/src/components/DisplaysPanel.jsx`),
  offered only where "Let people tick things off on it" is on.

## The old Siri grocery route stays gone

Settings → Evening used to set up a Shortcut that sent dictated groceries to
`/api/voice/grocery` with a token. That route exists only on the old
single-household server (`main`); on this one every request failed, and the
panel is still live on beta. On `feat/timers` it is replaced by an explanation
of the screen's microphone and of Siri and Home Assistant, pointing here.

**Do not bring the route back**, under that name or another. It takes what was
said as plain text, so the server would hold household content it can read —
the one thing the design rules out. Voice now reaches the household through its
own Home Assistant, which the server never sees. There is no grocery-by-voice
today; if it is wanted, it belongs in the event above, parsed on the screen.
