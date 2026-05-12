# Game Jam Context — Goose & The Artifact

> GoedWare Boss Battle Edition — 10-day jam  
> Captured from pre-jam brainstorm session. Use this as context for POC and spike preparation.

---

## Team

| Role | Experience |
|---|---|
| Programmer (First) | 4yr web dev (Ruby on Rails, Next.js), 1 game jam, beginner game dev |
| Artist | Beginner pixel artist, fast learner |
| Game Designer | Previous jam: puzzle design, tilemap/level design |

All three have little cross-role coding experience but are learning.

---

## Jam Requirements

- **Duration:** 10 days
- **Fixed requirement:** At least one clear Boss Battle
- **Main theme:** Revealed when jam begins (unknown at time of writing)
- **Judging categories:** Boss Battle, Art Style/Visuals, Audio/Sound Design, Theme
- **Target platform:** Browser (WebGL) preferred for more plays + votes

---

## Game Concept

### Elevator Pitch
A treasure hunter touched an ancient cursed artifact and was transformed into a goose. Now wielding a shotgun, he must fight his way to the artifact, defeat it, and break the curse to become human again.

### Narrative Arc

```
INTRO (cutscene)
  Treasure hunter touches artifact → transforms into goose

GAMEPLAY
  Navigate level → fight enemies → reach boss arena
  Phase 1: Fight giant slime (the artifact's guardian/container)
  Phase 2: Slime defeated and melts → artifact rises and attacks directly

ENDING (cutscene)
  Artifact defeated → goose transforms back into human
  (He still honks. Roll credits.)
```

### Why the Goose Has a Gun
He was holding it when he transformed. No further explanation needed. Lean into the absurdity.

### Why the Parry Mechanic Is Narratively Justified
The pink parryable projectiles are the artifact's energy. The goose can absorb them because he's already connected to the artifact through the curse. Spitting them back as a laser = using the artifact's own power against it.

---

## Genre & Format

| Decision | Status |
|---|---|
| 2D | ✅ Confirmed |
| Pixel art | ✅ Confirmed |
| Action | ✅ Confirmed |
| Side-scroll vs Top-down | ⚠️ Leaning sidescroll — confirm by end of Day 2 prototype |

**Sidescroll rationale:** Enables recoil-jump mechanic, more dramatic boss arena, better fits the action tone.  
**Risk:** Never done before by this team. If movement doesn't feel good by end of Day 2 → switch to top-down, no debate.

---

## Boss Design

### Phase 1 — Giant Slime

The slime is the container. It absorbed the artifact long ago and has grown powerful.

**Attack ideas:**
- Jump/slam (ground pound)
- Dash across arena
- Splash projectiles (spread shot)
- Summon small slimes
- Pink projectiles (parryable)

### Phase 2 — The Artifact

The slime melts and the artifact rises. This is the real boss.

**Visual identity (TBD by artist):**

| Option | Phase 2 Feel | Attack Style |
|---|---|---|
| Ruby / Blood Crystal | Dark, aggressive, sharp | Spike bursts, slashing beams |
| Ancient Eye | Unsettling, watching | Tracking lasers, clones |
| Golden Crown | Regal, commanding | Summons, area denial |
| Cracked Orb | Unstable, chaotic | Erratic, unpredictable patterns |

**Attack ideas:**
- Flying movement (no gravity)
- Fire laser (requires perfect dodge)
- Spike from ground (red indicator telegraph)
- More/faster pink projectiles (more parry opportunities)

### Phase Transition Moment

Recommended flow:
1. Slime "dies" → big splat, screen shake, music stops 1 second
2. Artifact slowly rises from slime puddle
3. 3-second window before Phase 2 begins (player breathes, repositions, maybe heals)
4. Music kicks back harder → Phase 2 starts

---

## Core Mechanics

### Must Have

| Mechanic | Notes |
|---|---|
| Sidescroll movement + jump | Spike — prototype Day 1 |
| Shooting (shotgun) | Mouse-aimed, bullet/projectile system |
| Parry (eat → laser) | Pink projectiles only. Core identity mechanic. Must solve early. |
| Boss Phase 1 + Phase 2 | State machine. Transitions. This is the jam requirement. |
| Win / Lose state | Lose = respawn at boss room entrance |
| Health system | Player HP + boss HP bar |

### Should Have

| Mechanic | Notes |
|---|---|
| Dash with i-frames | Roll dodge. Must time against "undodgeable" attacks. |
| Hit juice | Particle splash, hit effects, screen shake on impact |
| Cutscene (panel comic) | Intro + ending. Level 3 approach (see below). |

### Nice to Have (cut if time is short)

| Mechanic | Notes |
|---|---|
| Recoil-jump | Shoot down → fly up from recoil. Only makes sense in sidescroll. |
| Enemy types (1-2) | Keep to 1 max, or go straight to boss area |
| Tilemap complexity | 1 tileset, 1 area. Hollow Knight is reference, not target. |
| Audio integration | Easy to deprioritize — don't let it be Day 9 panic |

### Cut

| Feature | Reason |
|---|---|
| Weapon switching system | Simplified to: find double barrel, replaces pistol permanently |
| 2-3 enemy types | Cut to 1 or 0. Judges care about boss, not the hallway. |
| Handgun as starter weapon | May simplify to: player starts with shotgun, no progression |

---

## Cutscene Approach

**Use Level 3: Panel Comic**

```
Level 1 - Text box only
Level 2 - Text + static sprite
Level 3 - 3-4 illustrated panels, no animation   ← TARGET
Level 4 - Animated panels
Level 5 - Full animation                          ← DO NOT
```

**Cost estimate:**
- Artist: 6-8 hours (draws static panels)
- Programmer: 4-5 hours (panel viewer: show texture → advance on input → fade)

**Intro:** 3-4 panels (human touches artifact → becomes goose)  
**Ending:** 1-2 panels (goose defeats artifact → becomes human → honks anyway)

---

## Spike Roster

### 🔴 High Risk — New territory, core to the game

| Spike | Why it's risky | Mitigation |
|---|---|---|
| Sidescroll movement + gravity | New paradigm. Affects everything. | Prototype Day 1. Cut to top-down if broken by Day 2. |
| Boss State Machine | Multi-phase, timed transitions, attack patterns | Study one reference implementation before jam starts |
| Phase transition moment | Touches art + code simultaneously | Treat as own task, plan transition beats explicitly |

### 🟡 Medium Risk — Learnable, has references

| Spike | Why it's risky | Mitigation |
|---|---|---|
| Projectile / gun system | Bullet spawning, mouse aim, collision — moving parts | Godot has good built-ins. Solve early. |
| Parry mechanic | Timing window, projectile type detection, eat→laser state | Core mechanic. Do not leave for late. |
| Cutscene / panel system | New system | Scoped to Level 3. Manageable. |
| Dash with i-frames | Collision toggling easy to get wrong | Test feel aggressively. |
| Enemy AI | Any autonomous behavior has edge cases | Keep to 1 type max, simple patrol/shoot |

### 🟢 Low Risk — New but small

| Spike | Notes |
|---|---|
| Hit juice / particles | Godot CPUParticles2D, well documented |
| Screen shake | Camera offset, simple |
| Win / lose state | Logic flow, nothing hard |
| Health system | Data + UI |
| Transformation ending | Static visual swap + fade |

### ⚪ Hidden Spikes — Bite you when you forget them

| Hidden Spike | What actually happens |
|---|---|
| WebGL / browser build | Godot web export has quirks — audio, input, performance differ |
| Game feel tuning | Jump height, shot speed, dash distance — each needs many iterations |
| Boss difficulty balancing | Too easy = boring. Too hard = judges quit. Hard to tune without playtesters. |
| Art + code integration | Artist finishes sprite → programmer integrates → something breaks. Every time. |
| Scope creep | "What if we add just one more attack..." kills teams on Day 7 |
| AnimationPlayer complexity | Boss animations tied to state machine is harder than it looks |
| Audio integration | Easy to deprioritize → Day 9 panic |

---

## 10-Day Plan (Draft)

```
Day 1-2   → Prototype: sidescroll movement, jump, basic shooting
            GATE: Does it feel good? → Yes: continue. No: switch to top-down.

Day 3-4   → Boss skeleton: state machine, Phase 1 attacks, takes damage, dies

Day 5-6   → Full boss loop: Phase 2, transition moment, parry works, win/lose state

Day 7     → Polish: hit juice, screen shake, dash i-frames, panel cutscenes

Day 8     → Playtesting + difficulty balancing

Day 9     → Bug fixing, WebGL build, audio pass

Day 10    → Submit EARLY. Never on deadline day.
```

**Rule: No new features after Day 6.**

---

## Minimal Viable Game (the floor)

If everything goes wrong, this is still a submittable entry:

```
Player:    Goose. Moves, jumps, shoots forward.
Mechanic:  Parry (eat pink projectile → spit laser)
Mechanic:  Dash with i-frames
Boss:      Giant Slime → Artifact (2 phases)
  Phase 1: Normal bullets + pink parryable shots
  Phase 2: Faster, more pink, one "must dash" attack
Lose:      Player dies → respawn at boss entrance
Win:       Boss dies → HONK.
```

---

## Pre-Jam Action Items

- [ ] Programmer: Spend 2-3 hours prototyping sidescroll movement in Godot (just a rectangle that moves and jumps). Validate sidescroll decision before jam starts.
- [ ] Programmer: Study one boss state machine reference implementation in Godot.
- [ ] Artist: Decide on artifact visual identity (crystal/eye/crown/orb). This defines Phase 2's entire visual language.
- [ ] Team: Agree on the 3-bucket feature list (Must / Should / Nice to Have) before Day 1.
- [ ] Team: Plan the panel comic story beats for intro + ending cutscene.

---

## References

- **Cuphead** — parry mechanic (pink projectiles), boss phase design
- **Terraria (King Slime / Eye of Cthulhu)** — multi-phase boss, "ate something" boss concept
- **Hollow Knight** — tilemap visual quality reference (aspiration, not target scope)
- **Untitled Goose Game** — goose personality and absurdist tone