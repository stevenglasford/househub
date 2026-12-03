# Plugging CamWatch into a household

[CamWatch](https://github.com/stevenglasford/security) is a separate security
camera system — Python, YOLOv8 object detection, face recognition, its own
recordings on its own disk. You run it on your own hardware, and it works
perfectly well on its own.

HouseHub does not absorb it. It plugs into a running instance so your cameras
appear on the screens you already have here — the tablet by the door, your phone
— without that tablet ever holding CamWatch's password.

**If your cameras are already in Home Assistant, you do not need this page.**
Choose them like any other entity, under **Settings → Connections → Home
Assistant → Choose entities** — see [HOME-ASSISTANT.md](HOME-ASSISTANT.md). CamWatch is for households that run it
instead of, or as well as, Home Assistant. Connect both and their cameras share
one row on Today, Home Assistant's first
([below](#putting-cameras-on-today)).

**Settings → Connections.** Unless CamWatch is already connected, it is one line
under Devices: *"Cameras come from Home Assistant. Using a separate CamWatch
system instead? Connect it here ›"*. Tap it to open the panel. Once CamWatch is
connected, the panel is always shown there, as **CamWatch cameras**.

---

## What HouseHub adds

CamWatch has one shared password: anyone who has it can do everything. Plugging
it in here gets you three things it cannot do alone.

**Its own access control.** A viewer sees cameras; an admin configures them. A
wall display shows the back garden without holding the password.

**Revocation that means something.** Revoke a display and its camera access goes
with it, because the display never had the credential.

**Scope.** Pick which cameras HouseHub may show at all, and whether the server
will pass on alerts, recordings and faces.

## What appears on a screen

**Camera stills, on Today.** That is all, at the moment. The extra row on Today
([below](#putting-cameras-on-today)) is the one place CamWatch cameras appear,
and it shows a still from each that refreshes every four seconds — not the live
video stream.

**Alerts, recordings and faces are not shown on any screen yet.** The server can
pass them on, and the switches under **What to surface** decide whether it will,
but nothing in the app asks for them. This is not a recent loss: no screen has
shown them since CamWatch support was added. Until one does, switching them on
changes nothing you can see — and leaving **Enrolled faces** off costs you
nothing.

The same goes for the live MJPEG stream: the server can relay it, and no screen
plays it.

## What is not stored here

Nothing. No footage, no snapshots, no alert images, no faces, no recordings.
Streams and images are piped straight through and forgotten; they never touch
this server's disk, even briefly.

The only thing HouseHub keeps is the address and the password, both encrypted.

**Face data stays on your CamWatch machine.** It is biometric information —
special category data under GDPR Article 9 — and the right place for it is the
machine that already holds it. Letting HouseHub pass it on is off by default and
switched on separately from everything else.

---

## Setup

An admin does this.

1. **Settings → Connections → Connect it here ›** (see above)
2. Paste the address, e.g. `http://192.168.1.60:8000`
3. Paste your CamWatch password
4. **Test connection**, then **Connect**

A connection that fails the test is not saved.

Then, in the same panel:

- **Which cameras** — **Refresh list** to load what CamWatch has, then tick the
  ones HouseHub may show. Leave them all unticked for all of them. A camera left
  out here cannot appear anywhere in HouseHub, whatever is chosen on Today.
- **What to surface** — **Alert history**, **Recordings** and **Enrolled
  faces** (off by default; see above), then **Save**. These decide what the
  server will pass on; as above, no screen shows any of them yet.

## On a wall display

A display needs the **Home** permission to show cameras at all: tick **Home**
under **What it may show** when you add it (**Settings → Screens → Displays →
Add a display**). The same permission covers Home Assistant's cameras and
lights.

Even with it, a display only ever gets the cameras themselves. The server's
display routes offer the camera list, stills and the live stream, and nothing
else — never alerts, never faces, never recordings, whatever the switches above
say.

That distinction is deliberate. A screen in a hallway showing the garden right
now is useful. The same screen showing a scrollable history of everyone who came
to the door, or a list of enrolled faces, is a different thing — visible to
every guest, every delivery driver, anyone who walks past.

## Putting cameras on Today

**Settings → Screens → Extra row on Today**, then **Cameras**, puts camera
stills under the three Today columns. It is chosen separately for **Everyone**
and for each person's filter on Today (the *All* / name chips at the top), so the
shared screen can show the garden while a phone filtered to you shows the
shopping list. The filter is picked on each screen and starts at *All* whenever
the page loads; it does not follow who is signed in. A person with no choice of
their own follows Everyone.

The row shows cameras from both places at once:

- **Home Assistant** — the cameras chosen under **Choose entities**, under the
  names you gave them in **Settings → Connections → Devices**, minus any you hid
  there. Until anything at all is chosen under **Choose entities**, that is
  every camera Home Assistant has
  ([HOME-ASSISTANT.md, Step 4](HOME-ASSISTANT.md#step-4--choose-what-appears));
  see also [Cameras and lights on Today](HOME-ASSISTANT.md#cameras-and-lights-on-today).
- **CamWatch** — the cameras allowed under **Which cameras**.

Each source stands on its own: a household with only one connected gets that
one, and one that stops answering does not empty the row of the other.

Stills refresh every four seconds. Which cameras exist is re-read every 30
seconds, so a camera hidden or taken out in Settings leaves a tablet that has
been running for a week within half a minute, and a source that was down when
the tablet woke fills in once it is back. The row shows up to six cameras,
Home Assistant's first: with six or more Home Assistant cameras and no choice
made, no CamWatch camera makes it onto the row, so choose the ones you want.

**Choosing which.** Under the dropdown, tap the cameras you want; choose none
for all of them. The list is the same one the row draws from, so only a camera
the row could show can be chosen. When both sources have cameras, CamWatch's are
marked *(CamWatch)*.

A choice is taken literally. If none of the chosen cameras is available, the row
says *"The cameras chosen for this row are not available right now."* It never
falls back to every camera: choosing only the driveway must not become every
camera on the hallway screen because the driveway went offline.

In the picker, a **Show all** button beside the status line clears the choice.
It is there whenever something is chosen and there is at least one camera to
choose from; a choice with none of its cameras available then reads *"None of
the chosen ones are available — tap to choose again"*. If neither source has
any camera at all, the picker says only *"No cameras yet. Choose some in
Settings → Home Assistant, or connect CamWatch."*, with no **Show all**, and the
choice stays as it was.

On a wall display with nothing to show — no **Home** permission, or no cameras
— the row says *"No cameras to show on this screen."*, or the not-available
message above if the row has a choice of its own.

## Troubleshooting

**"Nothing is listening at that address."** Wrong port, or `https` where it
should be `http`. Try it in a browser first.

**"CamWatch rejected that password."** Usually a space picked up when copying.

**"That address points at the HouseHub server itself."** You used `localhost` or
`127.0.0.1`. Use the address other devices on your network use.

**A camera is in CamWatch but not on Today.** Check it is ticked under **Which
cameras** (or that none are), and, on a wall display, that the display has
**Home**. If the row has its own choice of cameras, a camera added since is not
in it until you tap it. Or the row is full: it shows six cameras at most, Home
Assistant's first, so choose the ones you want in the row's picker.

## Disconnecting

**Settings → Connections → CamWatch cameras → Disconnect** deletes the password
from this server. Your footage, faces and recordings are untouched — they were
never here.

Change the CamWatch password afterwards if you are disconnecting because
something went wrong.
