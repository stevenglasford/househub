-- 014_ha_voice.sql — wake-word voice: a second Home Assistant token, and who may have it.
--
-- docs/VOICE.md describes the path: a satellite microphone hears the wake word,
-- Home Assistant does wake-word detection and speech-to-text locally, and the
-- display's browser subscribes to Home Assistant directly and writes the timer
-- itself.
--
-- The HouseHub server is deliberately not in that path. It holds ciphertext and
-- no key; a transcript relayed through it would be the household's own words, in
-- the clear, on the one machine the entire design exists to keep them off. So
-- the server's whole job here is to hand out a credential and get out of the way.
--
-- WHY A SECOND TOKEN RATHER THAN REUSING THE EXISTING ONE. The token in
-- token_enc is the one the *server* uses to operate the house. Handing that to
-- every wall display would widen its blast radius considerably for no gain: a
-- credential that was reachable only from the server process becomes one sitting
-- in a browser on a screen anybody can walk up to.
--
-- It is worth being plain that this is mitigation, not a boundary. Home
-- Assistant has no scoped tokens -- any token can control anything that instance
-- can control. A separate `HouseHub Voice` user with local-access-only is a name
-- in the logbook and one switch to cut off, and that is all it is. docs/VOICE.md
-- says so to the household's face rather than implying the second token is safe.

ALTER TABLE household_home_assistant
  -- The `HouseHub Voice` user's long-lived token. Sealed under the server key
  -- and AAD-bound to the household id, exactly as token_enc is -- a row copied
  -- between households fails to open.
  --
  -- Nullable on purpose: a household may have Home Assistant connected for
  -- years and never want wake-word voice. Absent means "never set up", which is
  -- a different thing from voice_enabled = false ("set up, switched off"), and
  -- the Settings screen shows them differently.
  ADD COLUMN voice_token_enc BYTEA;

ALTER TABLE household_home_assistant
  -- Off unless somebody turns it on. The household-wide switch; a display also
  -- needs its own grant below, so this alone hands nothing out.
  ADD COLUMN voice_enabled BOOLEAN NOT NULL DEFAULT FALSE;

COMMENT ON COLUMN household_home_assistant.voice_token_enc IS
  'Long-lived token for the HouseHub Voice Home Assistant user, sealed under the '
  'server key. Deliberately separate from token_enc: that one operates the house '
  'from the server, this one is handed to browsers on wall displays.';

COMMENT ON COLUMN household_home_assistant.voice_enabled IS
  'Household-wide wake-word voice switch. A display also needs displays.voice_enabled.';

-- Per display, off by default.
--
-- The mitigation in docs/VOICE.md rests entirely on this: "a screen that does
-- not need to hear anything should not hold a token at all." A household switch
-- on its own would hand the credential to every screen the moment voice was
-- turned on anywhere, which is the opposite of what was promised.
ALTER TABLE displays
  ADD COLUMN voice_enabled BOOLEAN NOT NULL DEFAULT FALSE;

COMMENT ON COLUMN displays.voice_enabled IS
  'Whether this display may fetch the Home Assistant voice token. Off by default; '
  'household_home_assistant.voice_enabled must also be on.';
