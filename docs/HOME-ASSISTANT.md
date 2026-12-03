# Plugging Home Assistant into a household

HouseHub and Home Assistant are **two separate systems**. You run Home Assistant
yourself, on your own hardware, exactly as you would anyway. HouseHub does not
bundle it, does not host it, and does not have one of its own to share out.

Connecting them is per household. On a server running several families, each one
plugs in their own instance and sees only that. There is no server-wide setting,
deliberately — there used to be, and it would have shown every household on a
shared server the same house.

**Settings → Connections → Home Assistant.** Five minutes.

---

## What you need

- A working Home Assistant your phone can reach on the same network
- Its address, e.g. `http://192.168.1.50:8123`
- A long-lived access token

Nothing installed into Home Assistant. No custom component, no HACS repository,
no YAML. HouseHub talks to the REST API that is already there.

(Voice commands relayed through Home Assistant are a separate setup, and do not
work yet: the server endpoint they need does not exist, and three more things
stand in the way — see [VOICE.md](VOICE.md#three-more-things-that-block-it).
Nothing on this page needs them.)

---

## Step 1 — make a user for HouseHub

Do this rather than using your own account. HouseHub will hold a token that can
control your house, and a token scoped to a user you can see and revoke is worth
the extra minute.

1. **Settings → People → Add person**
2. Name it `HouseHub`, turn on **Allow person to login**
3. Give it a password you will not need again
4. Leave **Local access only** on if HouseHub is on your own network

> Home Assistant does not offer fine-grained permissions for normal users, so
> this account can still do a lot. What it buys you is a name in the logbook and
> one switch to cut off — which is the difference between "revoke HouseHub" and
> "change my own password and re-authorise everything I own".

## Step 2 — create the token

1. Sign in to Home Assistant **as that user**
2. Click the user's name (bottom left) → **Security** tab
3. **Long-lived access tokens → Create token**, name it `HouseHub`
4. Copy it — Home Assistant shows it once

## Step 3 — connect it

In HouseHub: **Settings → Connections → Home Assistant**

1. Paste the address and the token
2. **Test connection** — it reports what it found, e.g.
   *"Connected — 214 entities found (38 Sensors, 22 Lights, 9 Switches, 4 Cameras)"*
3. **Connect**

A connection that fails the test is not saved. A half-saved integration is worse
than none, because it looks connected.

## Step 4 — choose what appears

**Choose entities.** A typical Home Assistant exposes hundreds; a wall display
wants a dozen. Search, tick, save. The Home tab and the camera and lights rows on
Today ([below](#cameras-and-lights-on-today)) all draw from this choice.

**Until something is chosen, everything shows.** With nothing ticked, the server
passes on Home Assistant's whole list: the Home tab shows every entity Home
Assistant has, the camera row every camera, and the lights row every light,
switch, fan and blind (less anything hidden under **Devices**). Choose entities
before anything goes on a shared screen.

The Home tab itself does not wait for a choice: it appears as soon as Home
Assistant is connected, and on a wall display as soon as the display has the
**Home** permission. A screen that was already open when you connected reads
this once, when it loads, so reload it to see the tab.

Good picks for a screen by the door:

- the front and back cameras
- the lights people actually ask about
- door and window sensors
- outdoor temperature
- the front door lock — to *see*, not to open

## Step 5 — control, if you want it

**Let members switch things** turns on lights, switches, fans and blinds.

**Locks are treated differently and cannot be configured otherwise.** They can be
operated only by a signed-in member with adult access, never from a shared
display, whatever else is enabled. That is checked against the caller rather than
a stored permission, so there is no configuration that puts your front door on a
screen mounted next to it.

To give a shared display control: **Settings → Screens → Displays**, and when
adding the display tick what it may switch under **What it may switch**. Lights
and blinds are on that list. Locks are not, and cannot be added.

## Cameras and lights on Today

The Home tab is not the only place Home Assistant shows up. **Settings → Screens
→ Extra row on Today** can put a row of **Cameras** or of **Lights & devices**
under the three Today columns, chosen separately for Everyone and for each
person.

Both rows read the same view of your devices as the Home tab, so the same rules
apply:

- **Only what you chose in Step 4 can appear** — and, as on the Home tab, until
  anything at all is chosen there, that means everything
  ([Step 4](#step-4--choose-what-appears)).
- **Your names and Hide apply.** Whatever you called a camera or a lamp under
  **Settings → Connections → Devices** is what Today calls it, and anything you
  **Hide** there is kept off Today too. A hidden light can be neither seen nor
  switched from the row.
- **A wall display needs Home.** Without the **Home** permission, ticked under
  **What it may show** when the display is added, neither row has anything to
  show; the camera row says *"No cameras to show on this screen."*, or that the
  chosen cameras are not available if the row has a choice of its own.
  Switching from a display also needs the kind of device ticked under **What it
  may switch**, and **Let members switch things** on. Locks never appear in the
  lights row.

The camera row shows stills, refreshed every four seconds, up to six of them. It
re-reads which cameras there are every 30 seconds, so a camera you hide leaves a
tablet that has been running for a week within half a minute, and a Home
Assistant that was down when the tablet woke fills the row in once it is back.
The lights row re-reads every six seconds and shows up to twelve lights,
switches, fans and blinds.

**Choosing which.** Each row has a picker under its dropdown: tap the ones you
want, or choose none for all of them. A choice is taken literally — choosing
only the driveway camera never turns into every camera on the hallway screen
because the driveway went offline. If none of the chosen ones is available, the
camera row says *"The cameras chosen for this row are not available right
now."*; the lights row just says *"Nothing to show. Connect Home Assistant in
Settings."* In the picker, **Show all** clears the choice. It is there whenever
something is chosen and there is anything at all to choose from, and a choice
with nothing available then reads *"None of the chosen ones are available — tap
to choose again"*. With nothing to choose from, the picker says only *"No
cameras yet…"* or *"No devices yet…"*, and offers no **Show all**.

If CamWatch is connected too, its cameras join the same row; see
[CAMERAS.md](CAMERAS.md#putting-cameras-on-today).

---

## Why it is set up this way

**Why a token instead of signing in?** Home Assistant's API has no OAuth flow for
third-party servers. A long-lived token is the mechanism it offers.

**Why does the server hold the token rather than my browser?** Two reasons, and
both are stubborn:

1. Home Assistant usually sits on a private address your phone cannot reach from
   outside the house. The server can.
2. Its camera endpoints reject long-lived tokens passed in a URL. A browser
   cannot fetch a snapshot directly even if you wanted it to, so the server
   proxies them — which is also what makes a camera tile a plain image that
   keeps working.

**So is it end-to-end encrypted?** No, and it is the one part that is not. The
token and address are sealed under the server's own key, the same treatment as
calendar subscription URLs. A stolen database yields nothing. A fully compromised
host yields the token. That is written down in
[THREAT-MODEL.md](THREAT-MODEL.md) rather than glossed over.

Everything your household actually writes — the calendar, chores, notes — stays
encrypted with a key the server does not have. The integration is plumbing to a
separate system and never touches the vault.

---

## Running both on one machine

They coexist fine. Home Assistant on `:8123`, HouseHub on `:4000` behind your
proxy. Use the machine's LAN address rather than `127.0.0.1` — HouseHub refuses a
loopback address, because from inside its container that points at HouseHub
itself, not at Home Assistant.

If HouseHub is in Docker and Home Assistant is on the host:

```
http://host.docker.internal:8123      # with the hostnet overlay: http://<LAN IP>:8123
```

---

## Troubleshooting

**"Nothing is listening at that address."** Wrong port, or `https` where it
should be `http`. Try the URL in a browser first.

**"Home Assistant rejected the access token."** Usually a newline or a space
picked up when copying. Create a fresh one and paste carefully.

**"That address points at the HouseHub server itself."** You used `localhost` or
`127.0.0.1`. Use the address other devices on your network use.

**Connected, but the Home tab is missing.** The screen was open before you
connected and has not checked again — reload it. If it is still missing, Home
Assistant is not connected for this household (Settings → Connections → Home
Assistant offers **Disconnect** only when it is). On a wall display, the display
was added without **Home** under **What it may show**.

**The Home tab or Today shows everything Home Assistant has.** Nothing is chosen
yet, which means everything ([Step 4](#step-4--choose-what-appears)) — Settings
→ Connections → Home Assistant → Choose entities.

**Cameras show "No signal" on the Home tab.** Home Assistant could not return a
still for that camera — it is offline, or Home Assistant cannot reach it either.
Check it renders in Home Assistant first. The tile does not retry by itself, and
a single slow response is enough to cause this: once Home Assistant renders the
camera, switch away from the Home tab and back, or reload the screen.

**On the Home tab but not on Today.** The Today row has a choice of its own that
does not include it — tap it in the row's picker, or **Show all**. Or the row is
full: it shows six cameras, or twelve lights and switches, at most, and puts Home
Assistant's cameras before CamWatch's.

**Tiles are stale.** State is cached for four seconds and camera stills for one,
so several screens polling at once do not hammer your instance.

## Disconnecting

**Settings → Connections → Home Assistant → Disconnect** deletes the token from
this server.

**Then revoke it in Home Assistant too.** Deleting our copy does not stop the
token working — only Home Assistant can do that. Profile → Security →
Long-lived access tokens → delete.
