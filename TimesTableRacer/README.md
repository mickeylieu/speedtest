# 🏁 Times Table Racer

A native iOS speed-running game that makes times-table practice genuinely
fun, so kids practise daily because they *want* to beat their own times.
It is the [Times Table Maker worksheet app](../) come alive: same sunny
palette, same Fredoka + Nunito lettering, the same row-AND-column shuffle
(so kids recall facts instead of counting along a pattern), and the same
300-joke bank — now as collectible cards.

- **Swift + SwiftUI**, SwiftData persistence, Swift Charts for progress
- **Fully offline** — zero network calls, no accounts, no ads, no
  third-party SDKs; built for the App Store **Kids** category with a
  **"Data Not Collected"** privacy label
- iPhone + iPad, haptics on every answer, playful synthesized sounds
  (respects the silent switch, plus an in-app mute)

## Game modes

| Mode | What it is |
|---|---|
| 🏁 **Grid Sprint** | The flagship speedrun: a full shuffled grid (6×6, 10×10 or 12×12) against a count-up clock |
| 🚀 **Table Sprint** | One table (e.g. just the 7s), 12 answers, super quick sessions |
| 🦖 **Tricky Twelve** | Adaptive boss round built from the racer's 12 slowest / least accurate facts |
| 📅 **Daily Race** | One shared seed per day — the whole family races the *identical* grid for the family leaderboard |

**Core loop:** the active cell is highlighted, kids type on a big friendly
number pad (never the system keyboard), and answers auto-submit when the
digits reach the expected length. Correct → pop + haptic tick, the cell
fills, auto-advance. Wrong → gentle wobble (no harsh buzzer), **+2 s**
penalty, try again. Two misses → the answer is revealed (+4 s total), the
fact is flagged for review and feeds the next Tricky Twelve. Finishing
always celebrates — there is no "game over", only times to beat. A new
personal best brings confetti, bonus tokens and a fresh joke card.

**Tokens & rewards:** +1 per correct answer (×2 on a 5+ fast-answer "On
fire!" streak), +25 for a new PB, +15 for 100% accuracy, a daily streak
bonus, and badge bonuses. Spend in the Reward Shop on mascots, grid
themes (candy / space / chalkboard / rainbow), confetti styles and Joke
Packs. Collect all 300 jokes in the album.

**Measuring improvement:** every run stores a response time for every
individual fact. A fact counts as *mastered* when its median response
time over the last 10 attempts is under 3 s with ≥90% first-try accuracy.
Kids see a weekly "you're getting faster!" chart, a 12×12 speed heatmap
(everyone's 7×8 shows up instantly) and a streak calendar. The Parent
Corner — behind a written-multiplication parental gate — adds per-table
mastery, weekly summaries, profile management and a full JSON export via
the share sheet for backup or moving devices.

## Project layout

```
TimesTableRacer/
├── TimesTableRacer.xcodeproj      # Xcode 16+ project (synchronized folders)
├── TimesTableRacer/
│   ├── App/                       # @main entry, root navigation
│   ├── Engine/                    # Pure game logic: grid generation, timing,
│   │                              #   scoring, streaks, mastery — no UI imports,
│   │                              #   ready for a future Android/web port
│   ├── Persistence/               # SwiftData models, run recorder, stats
│   │                              #   queries, JSON export, Game Center stub
│   ├── Data/                      # 300-joke bank, shop catalog, mascots
│   ├── UI/                        # All SwiftUI screens + theme + feedback
│   └── Resources/                 # Asset catalog (icon), fonts, sounds
└── TimesTableRacerTests/          # Engine + persistence unit tests
```

The engine layer is deliberately framework-free (Foundation only) and the
persistence layer is thin, so the game design can be ported without
rewriting the rules.

## Requirements

- **Xcode 16 or newer** (the project uses synchronized folder groups)
- **iOS 17.0+** deployment target

> The brief asked for iOS 16+; SwiftData (requested for persistence)
> requires iOS 17, so 17.0 is the floor. To support iOS 16, swap the
> three `@Model` classes for Core Data or a JSON file store — the rest of
> the app doesn't touch SwiftData directly.

## Running it

1. Open `TimesTableRacer/TimesTableRacer.xcodeproj` in Xcode.
2. Pick the **TimesTableRacer** scheme and any iPhone/iPad simulator, and
   run (⌘R). Tests: ⌘U.

### On a real device

1. Select the `TimesTableRacer` target → **Signing & Capabilities**.
2. Choose your **Team** (a free Apple ID team works for development) and
   change the bundle id from the placeholder `com.example.timestableracer`
   to something you own, e.g. `com.yourname.timestableracer`.
3. Select your device, run, and on first launch trust the developer
   certificate in *Settings → General → VPN & Device Management*.

Everything works in airplane mode — there is nothing to configure, no
servers, no keys.

## App Store Connect (Kids category) checklist

1. **Bundle id / app record**: register your real bundle id, create the
   app in App Store Connect.
2. **Category**: choose **Kids**, and the appropriate age band (6–8 or
   9–11 fit the content).
3. **Privacy label**: select **"Data Not Collected"** — the app has no
   analytics, no tracking, no network calls, and stores everything in the
   app's local SwiftData store.
4. **Parental gate**: already implemented — external-facing actions
   (deeper stats, data export, profile deletion, any future Game Center
   toggle) live behind a written multiplication gate in Parent Corner.
5. **Third-party code**: none. The only bundled third-party assets are
   the Fredoka and Nunito fonts (SIL Open Font License, included as
   `OFL-*.txt` in Resources/Fonts).
6. **Ads / links**: none, nothing to declare.
7. **Game Center**: intentionally not enabled in v1. The integration seam
   (`Persistence/GameCenterStub.swift`) documents how to add it later
   behind the parental gate, with reserved leaderboard identifiers.

## Design notes

- **Determinism**: the Daily Race grid comes from a SplitMix64 generator
  seeded with the local date, so every device deals the identical grid
  with no server. (`Engine/SeededRandom.swift` — do not change the
  algorithm or seed derivation.)
- **Fairness of the clock**: the visible clock is wall time + penalties;
  per-fact response times exclude penalties so mastery stats measure
  recall speed, not mistakes.
- **Accessibility**: answer feedback is icon + motion + colour (never
  colour alone), touch targets are ≥44 pt, VoiceOver labels cover the
  pad, boards and leaderboards, and reduced-motion users still get all
  information textually.
- **Sounds** are tiny synthesized WAVs (no harsh buzzer anywhere); audio
  uses the `.ambient` session so the ring/silent switch always wins.
