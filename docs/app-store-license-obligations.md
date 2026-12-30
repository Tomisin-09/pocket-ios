# App Store license-agreement obligations

Tracks the Apple Developer Program License Agreement (ADPLA) clauses that bind
concrete Pocket features, so the obligation is visible against the feature that
triggers it. Not legal advice — a working checklist. Clause numbers reference the
ADPLA reviewed 2026-07-09.

## How to use this
When you build or change a feature listed under "Triggered by," re-check the
matching obligation. When you add a feature that touches audio recording, Apple
Music, user data, bundled content, or payments, add a row.

## Obligations

### MusicKit / Apple Music — Attachment 3.3.6.D
**Triggered by:** any Apple Music browse/metadata use. Reinforces
[ADR 0001](decisions/0001-audio-source-local-first.md).

**Currently NOT triggered — v1 uses no MusicKit at all.** There is no MusicKit
import, no `MPMediaLibrary`/`MPMediaPicker`, and `SongRef.appleMusic` is
constructed only in tests. `MediaPlayer` is imported solely for
`MPRemoteCommandCenter` / `MPNowPlayingInfoCenter` (lock-screen transport), which
is not MusicKit and needs no permission. `NSAppleMusicUsageDescription` was
removed from `Info.plist` during submission prep for exactly this reason.

Re-read the list below the moment anyone proposes an Apple Music browse path —
and re-add the usage string in that same commit:

- Do **not** download, upload, or modify MusicKit content.
- Do **not** cache MusicKit content, and do **not** sync it with any other content.
- Do **not** charge for, or indirectly monetize, access to Apple Music (no IAP,
  ads, or gating built on it).
- If you offer playback, it must be **full songs** with standard play/pause/skip
  controls (no previews-as-product, no misrepresenting the controls).
- Only render MusicKit content **through** the MusicKit APIs — album art and
  music text may not be used separately from playback/playlist management.
- User metadata (playlists, favorites) may be used only for a clearly-disclosed
  feature directly relevant to the app.
- Follow the Apple Music Identity Guidelines when displaying anything.

**Pocket's line, if it is ever built:** Apple Music would be browse/metadata only.
The practice engine never touches Apple Music audio, and Apple Music metadata is
not persisted beyond what a visible, directly-relevant feature needs.

### Audio recording indicator — §3.3.3.A
**Triggered by:** practice-take mic recording (ADR 0069, when built).

- Show a **reasonably conspicuous** indicator whenever recording is happening.
- The app may **not** be designed to record others without their awareness.
- Build the indicator into the recording UI from the first slice, not as polish.

### Content rights in bundled audio — §3.3.4.A
**Triggered by:** any seeded/demo/bundled audio or musical content shipped in the
app (not user-supplied files).

**Triggered since 1.7**, whose band plays other people's recordings and patterns:

- **The keys, the guitar and the drum kit** are CC0 1.0 (ADR 0357). Each file is traced to its
  library in the `*-provenance.json` that ships beside it. Nothing is owed for them, and they're
  credited in **Sound credits** all the same.
- **Eighteen grooves are AB Composer's patterns** (ADR 0425). He wrote them, and agreed in writing on
  2026-12-30 to full creative use of them for Red Moon. Keep his email and his invoice: they're the
  proof. He didn't name the public source, whose licence lets nobody else use what's in it. He's credited
  in **Sound credits**.
- **None of his drum sounds are in the app.** His permission doesn't say where they came from, and a sound
  that comes with music software or in a sample pack can be fine in a song and still not be ours to ship.
  Every groove plays on the CC0 kit (0425 D4).

So the App Store Connect **Content Rights** answer **changes with 1.7's submission**: the app does
contain third-party content, and we have the rights to it. Up to 1.6.1 it said "no third-party
content", which was right: ADR 0148 §7 had deleted the bundled demo track, and `Song.sample()` is a
tone *generated at runtime* by `SampleToneGenerator`, embodying no master recording and no
composition of anyone else's.

Re-read this section the moment anyone proposes bundling anything more:

- Master recordings and compositions embodied in the app must be **wholly owned
  by you or licensed fully paid-up**, with no per-play fees owed by Apple or you.
- User-supplied local/iCloud files are the user's responsibility; shipped content
  is yours to clear.

### Privacy & user data — §3.3.3
**Triggered by:** any data collection, journal/notes sync, analytics.

- Ship a **privacy policy** (in-app and/or on the store listing).
- Get consent before collecting user/device data; use it only for a
  directly-relevant purpose.
- No permanent device-based identifier used to uniquely identify a device.
- Only declare Info.plist usage strings / entitlements the app actually exercises
  (already enforced in AGENTS.md).

### AI usage — §3.2(h)
**Triggered by:** the Claude-backed features via the backend proxy
([ADR 0002](decisions/0002-ai-proxy-backend.md)).

- Don't use AI to generate infringing or harmful content.
- Don't use one provider's model output to train another model.
- Secrets stay in the backend proxy only (already enforced in AGENTS.md).

### Paid features / IAP — Schedule 2
**Triggered by:** charging for anything (e.g. a premium planner tier).

- The base agreement covers **free** apps only. Before charging, separately
  accept **Schedule 2**; all in-app purchases must flow through Apple's IAP
  system (subject to commission).

### Terms of Use (EULA) — App Review Guideline 3.1.2 / Schedule 2
**Triggered by:** shipping any Terms link, and required once auto-renewable
subscriptions ship. **Red Moon ships none since [ADR 0237](decisions/0237-red-moon-is-free.md)**
(the Red Moon Pro subscription of ADR 0112 was never sold and is removed), so 3.1.2's
metadata requirement does not apply today. The in-app link stays: the licence applies to every
App Store app.

- **Decision (2026-07-23): no custom Terms of Service until the Oracle AI tier
  introduces its own service relationship.** Apple's [standard EULA](https://www.apple.com/legal/internet-services/itunes/dev/stdeula/)
  applies by default and satisfies the required "Terms of Use (EULA)" link for
  both the free app and the Pro subscription. Don't re-litigate writing a custom
  ToS for v1 or Pro.
- **If a subscription ever ships** (only the Oracle, strictly additive — ADR 0237 D3; this was
  written for Red Moon Pro, which never sold): the purchase screen and the App Store description
  must both carry a
  functional **Terms of Use (EULA)** link (Apple's standard URL is acceptable)
  **and** a Privacy Policy link, plus the subscription disclosure text (title,
  duration, price/period, auto-renewal). The Terms link already ships in
  **Settings → About** (`SettingsView.appleStandardEULA`).
- **When Oracle AI ships:** write a custom ToS (acceptable-use for the proxy,
  liability disclaimer for AI output, England & Wales jurisdiction) and repoint
  the link. See [ADR 0092](decisions/0092-ai-strategy-boundaries-and-foundations.md).

### Privacy Policy link & hosting — §3.3.3 / Guideline 5.1.1
**Triggered by:** App Store Connect (privacy-policy URL is mandatory) and the
in-app link.

- **Source of record:** [docs/privacy-policy.md](privacy-policy.md) — standalone
  Red Moon Practice policy with the real controller details (Deco Operations Ltd,
  company 17032490, ICO ZC112793).
- **In-app link:** ships in **Settings → About** (`AboutSection.privacyPolicy`, which the
  paywall's link uses too). Since 1.5 it points at Red Moon's own policy,
  `https://www.redmoonpracticestudio.co.uk/privacy`; 1.4 and 1.4.1 point at the
  `decooperations.co.uk/privacy#red-moon-practice` anchor.
- **Standalone:** done. Red Moon's own policy is live at
  `https://www.redmoonpracticestudio.co.uk/privacy`, from `app/privacy/RedMoonPrivacyBody.tsx`
  on the `site` branch (ADR 0306); App Store Connect's URLs moved to that domain on
  2026-11-16. The Settings link moved to it in 1.5, the update after 1.4.1; the old
  anchor on Deco Operations' page stays for the builds already shipped.
- **Keep it true:** since ADR 0239 the policy says the app collects **no usage
  data** — no analytics, nothing about how it is used — and that the only thing it
  sends is a support message the player writes and taps Send on. Usage figures come
  from App Store Connect, which Apple collects. Analytics software, a crash
  reporter, Sign in with Apple, or the AI proxy would each break that wording —
  update the policy **and** the App Privacy label *before* such a feature ships.

### Third-party packages
**None ship.** The Aptabase Swift SDK (MIT) was the only one, and ADR 0239 removed
it with analytics. A package added later brings its own licence terms and,
possibly, its own `PrivacyInfo.xcprivacy` — re-read both before it lands.

## Standing risks (not feature-gated)
- **Indemnification is broad (§10)** — including third-party IP and harmful-content
  claims. Argues for being conservative about any third-party or user-uploaded
  content the app displays or shares.
- **Apple's liability to you is capped at $50 (§13)**; software is "as is" (§12).
- **Apple can reject/remove the app or revoke certs at its discretion**
  (§6.9, §5.4).
- **No public screenshots/reviews of pre-release OS betas** (§9.1) — relevant to
  device beta testing.
