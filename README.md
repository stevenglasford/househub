# HouseHub

A self-hosted wall display and shared organiser for people who live together —
calendar, meals, chores, groceries, projects, and a nightly check-in — where the
server that stores it all **cannot read any of it**.

Built originally for one household of two. Rebuilt so it works for any household
of any shape, and so that running it for other people does not require them to
trust you.

```
        password ──PBKDF2──> key ──unwraps──> your identity key
                                                     │
              household key <──── ECDH-ES ───────────┘
                     │
                     └── AES-256-GCM ──> everything your household writes
```

The server holds ciphertext, wrapped keys it cannot open, and the minimum needed
to decide who may fetch which blob. That is the whole design, and everything
else follows from it.

---

## What it does

- **Today** — a glanceable dashboard: schedule, meals and to-dos in three
  columns, sized to fit a wall tablet without scrolling
- **Calendar** — colour-coded week view, merging read-only Google/Apple feeds
  with events added here
- **Meals** — breakfast/lunch/dinner per person, eat-in or to-go, with who's
  cooking
- **To-dos** — recurring chores and one-off tasks; missed items carry over
- **Reminders** — any chore or task can chime if it isn't done by a set time,
  repeating until it is and stopping at a cutoff. A banner, or a full-screen
  takeover for the ones that matter. Snoozes are shared, so silencing it on a
  phone quiets the tablet too. See [docs/REMINDERS.md](docs/REMINDERS.md)
- **History** — a window back over completed chores, tasks and projects (7 days
  to 3 months), with a per-person tally and the ability to correct who got credit
  after the fact
- **Grocery** — a shared list, sorted by aisle or store, with purchase history
- **Projects** — house projects with percent-complete tracking
- **Agenda** — things to talk about tonight, filed into a dated archive
- **Nightly check-in** — a short walkthrough of only what needs attention, with
  a conversation question **generated locally by Ollama** rather than drawn from
  a fixed list that goes stale in a fortnight
- **Displays** — permanent links for always-on screens, each showing only what
  the admins chose
- **Home Assistant** — plug your own instance into your household: lights,
  sensors, cameras, and optional control. Lights and blinds work from a shared
  display; locks never do. See [docs/HOME-ASSISTANT.md](docs/HOME-ASSISTANT.md)
- **Cameras** — from Home Assistant, from your own
  [CamWatch](https://github.com/stevenglasford/security), or both: stills on
  Today that refresh every few seconds, and Home Assistant's on the Home tab too.
  Passed through, never stored here. CamWatch's alerts, recordings and faces are
  not shown on any screen yet. See [docs/CAMERAS.md](docs/CAMERAS.md)
- **Devices** — name, group into rooms and reorder everything Home Assistant
  exposes, so the wall display reads like a home rather than an entity registry

## What makes it different

**End-to-end encrypted.** Household content is sealed in your browser under a
key derived from your password. The operator — including whoever sells you
hosting — sees ciphertext. So does anyone who steals the disk or serves a
warrant.

**Your password never reaches the server.** The browser stretches it and sends a
derived proof; the server stores an Argon2id hash of *that*. A server logging
every request still cannot open your household.

**Households of any shape.** Any number of admins — co-parents, three partners,
whatever your home is. Plus adults, dependants with their own accounts, and
read-only viewers.

**Adding a member is a two-step handshake the server only relays.** They publish
a public key; an existing admin's device wraps the household key to it. An
operator who forges the first step still cannot perform the second, so they
cannot insert themselves into your family.

**Displays need every admin to agree.** One admin proposes a wall screen; the
others sign off. This is enforced by the fact that activation requires a key
wrap only a member device can perform — not by an `if` statement someone could
patch out.

**AI is local by default, and the choice is the household's.** Inference goes to
Ollama on your own machine unless a household deliberately picks something else.
An operator may offer Claude, ChatGPT or a remote Ollama — but offering one
routes nobody to it: each household chooses, and a non-local choice needs that
household's recorded consent, because their context would leave the machine.

**Tell it what kind of home this is.** "Team-building for platonic housemates"
and "sexual discovery for partners" produce very different check-in questions,
and the app has no business guessing which you are.

**Open source, MIT.** Host it for your family, or for a hundred.

## Coming from the old HouseHub?

Everything moves across — people, chores and their full completion history,
tasks, meals, notes, projects, the agenda archive, check-in history and calendar
subscriptions. **Settings → Import from the old HouseHub**, drop the old
`househub.db` on, and read what it found before committing.

The conversion happens entirely in your browser, because the server cannot read
your household and so could not do it for you. See
[docs/MIGRATING.md](docs/MIGRATING.md) — particularly the bit about copying the
`-wal` file, which is the one way to lose recent data.

## Quick start

```bash
git clone https://github.com/stevenglasford/househub
cd househub

cp deploy/env.example .env
./scripts/generate-secret.sh >> .env
$EDITOR .env                       # set PUBLIC_URL and POSTGRES_PASSWORD

docker compose -f deploy/docker-compose.yml up -d
```

Then put HTTPS in front (`deploy/Caddyfile`) and open your domain.

> HouseHub decrypts in the browser with Web Crypto, which browsers only expose
> over HTTPS or on `localhost`. Over plain `http://` from another machine it
> cannot decrypt anything.

**[docs/INSTALL.md](docs/INSTALL.md)** is the full walkthrough — one household,
a server for several families, or everything switched on.

## Privacy and your data

**[docs/PRIVACY.md](docs/PRIVACY.md)** covers what is stored, for how long, and
how to get it out or delete it. In short: export your account data or your whole
household from **Settings → Your data**, and delete your own account from the
same place — every role can, because a right only some people can exercise is
not a right.

The awkward part, stated there rather than buried: deleting your account cannot
remove your name from a shared household's calendar, because the server cannot
read that calendar. A member has to.

## Security

**[docs/THREAT-MODEL.md](docs/THREAT-MODEL.md)** is the honest version: what is
protected, what is not, and the known weaknesses. Short form —

| An attacker with | Can read |
|---|---|
| Network traffic | Nothing but timing and volume |
| A database dump | Nothing |
| Database + `SECRET_KEY` | Emails, calendar URLs, wallet config. **No household content** |
| A member's password | That member's households |

The limits, stated rather than buried: the E2E code is delivered by the server,
so an operator who modifies it can defeat it — self-host if that is your threat
model. A display device holds the household key even when it renders three
panels. Removing a member requires a key rotation to be complete.

Verify the claims, from the repository root:

```bash
(cd server && npm test)         # 216 tests: crypto, SSRF, archives, end-to-end
(cd web && npm test)            # 410 tests: the browser side, encryption included
node security/pentest/run.js    # 90+ attack probes; exits non-zero on HIGH+
```

What each needs:

- **The server suite** needs PostgreSQL, through `DATABASE_URL` (or the `PG*`
  variables), and **wipes every user and household in it**, with everything
  that hangs off them — point it at a throwaway database, never a real one. Run it on its own: its files share that
  database, and two runs at once fail for no reason either can explain. A few
  CalDAV tests look up `caldav.icloud.com`, so they fail without outbound DNS.
- **The web suite** needs no database. Eighteen legacy-import tests read a
  database that `python3` generates first; without Python they skip.
- **The attack suite**, with no `TARGET` set, starts a temporary server in the
  same process on a free local port and migrates the database it is given, so it
  needs PostgreSQL too. `TARGET=https://…` points it at a real deployment
  instead — only one you run.

Both `npm test` commands pass on Node 20, which `deploy/Dockerfile` ships, and on
Node 22.

The end-to-end suite asserts the architecture directly — that the database holds
no plaintext, that a wrapped key cannot be moved between members, that one admin
cannot activate a display alone.

## Layout

```
server/
  src/
    crypto/        server-side sealing, Argon2id, TOTP, tokens
    db/            pool, forward-only migration runner, schema
    middleware/    auth, CSP and CSRF, DB-backed rate limits, errors
    routes/        auth, households, vault, invites, displays, ai, admin
    services/      ollama, check-in prompts, calendars, SSRF-safe fetch,
                   home assistant, wallets, billing, upgrades, safe unzip, audit
    integrations/  the registry a household plugs its own systems into
web/
  src/
    lib/crypto.js  the end-to-end layer  <-- read this one first
    lib/session.js keys in memory, sealed load/save
    api.js         the seam: same six functions the UI always used
    App.jsx        the household UI, unchanged by encryption
docs/              install, self-hosting, threat model, privacy,
                   home assistant, cameras
security/pentest/  the attack suite
deploy/            Dockerfile, compose, Caddy, nginx, systemd
```

The reason `App.jsx` needed no changes is `api.js`: it still exports
`loadState()` and `saveState()` with the same signatures, and does the sealing
underneath. Nothing above that file knows encryption exists.

## Development

```bash
cd server && npm ci && npm run migrate
cd ../web && npm ci

# two terminals
cd server && npm run dev        # API on :4000
cd web    && npm run dev        # Vite on :5173, proxying /api
```

Schema changes go in a **new** file under `server/src/db/migrations/`. Applied
migrations are immutable and the runner will refuse to start if one is edited.

## Contributing

Pull requests welcome. Two rules:

1. **Nothing may give the server the ability to read household content.** If a
   feature seems to need it, it belongs in the client.
2. **AI inference stays local.** No remote providers, no API keys.

Run `npm test` in `server/` and in `web/`, and `node security/pentest/run.js`,
before opening a PR.

## Licence

MIT — see [LICENSE](LICENSE).
