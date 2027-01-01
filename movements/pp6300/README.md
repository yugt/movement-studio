# Patek Philippe Grandmaster Chime 6300

A working study of the reference 6300, calibre 300, in 627 parts: both dials, the case that turns in its lugs, the
going train and escapement, grande and petite sonnerie, minute repeater, alarm, date repeater, perpetual calendar with
the year in four digits, moon and second time zone. On the page it runs in real time, shows the real date, and strikes
when asked.

This is an independent study, not the maker's drawings. The calibre has 1366 components; what an official source states,
what photographs or patents show and what is our own design is listed part by part in
[docs/EVIDENCE.md](docs/EVIDENCE.md). No source shows the movement's layout in full, so most shapes, depths and levels
are ours.

## Layout

|                                                                                                                   |                                                                                          |
| ----------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| `src/Layout.elm`                                                                                                  | every axis, wheel and level: one table for all modules                                   |
| `src/State.elm`                                                                                                   | everything that moves the watch; poses are pure functions of it                          |
| `src/Exterior/`, `Going/`, `Strike/`, `Alarm/`, `DateRepeater/`, `Calendar/`, `Keyless/`, `Frame/` and `Year.elm` | the modules: solids, poses, declared fits and the studies that check them                |
| `cad/`                                                                                                            | the exact-solid checks and the page's meshes                                             |
| `docs/DESIGN.md`                                                                                                  | how the model is built and who owns which space; `CONTRIBUTING.md` says how to add to it |
| `docs/MOVEMENT.md`, `PATENTS.md`, `EXTERIOR.md`                                                                   | what is known, with sources                                                              |

## Run

From the top of the repository, after `npm ci`:

```sh
npm run dev                     # then open /pp6300/
npm test -w pp6300
npm run verify:cad -w pp6300    # every solid, every pair, every study; --exact skips the mesh shortcut
npm run evidence -w pp6300      # regenerates docs/EVIDENCE.md
npm run cover -w pp6300         # public/cover.webp, from the built page
npm run export:step -w pp6300   # dist/pp6300.step
```

The page reads its state from the address: `?at=2027-02-28T23:59:50` (local time), `play=0`, `speed=5`,
`mode=grande|petite|silent`, `zone=3`. A normal build rebuilds only the solids that changed, in `public/cad-nominal.*`
(not committed).

## What is checked

`verify:cad` builds every part as an exact solid, in one body, and intersects all pairs at rest and through the studies.
Pairs whose meshes prove them apart are not intersected (`cad/near.mjs`; `--exact` does it for all). It also lists parts
that nothing holds. Two parts count as touching when their meshes are within 0.03 mm, which does not prove a real pin or
bore there. Nothing here says anything about force, tolerance, wear or timekeeping.

The tests compare what the mechanisms show and strike with plain arithmetic, with planted faults.

## What is not modelled

Where a link is missing below, the program sets the state of the parts it would move.

- **Strikework.** What gathers the racks and holds the last tooth; the hold of the surprise piece is assumed. The drive
  from the strike barrels' arbor to their winding ratchet is missing too.
- **Alarm.** The link from its release lever to the strike train, and the wheel from the crown's position A to the alarm
  train. The alarm's differential has 48, 14 and 48 teeth where the patent gives 72, 25 and 72, for want of room.
- **Date repeater.** The train from its take-off to the racks, and their gathering.
- **Alarm and date repeater pushers.** They stand in the case without travel, link or spring. The correctors have no
  return springs beyond those of the levers they press.
- **Power.** The reserves are numbers: the movement runs down in 72 hours and stops, the strikework by what it strikes.
  The differentials that would read them off the barrels are not there, and amplitude does not fall.
- **Crown.** Its angle jumps when it is pulled to another position, and the position hand stands about 1° off its marks.

Also open:

- No part floats, but some are held only by what they mesh with or follow: the strike differential's planets, cage and
  balls, the sliding pinion, the rocking idlers, the repeater's pusher and rod, and the rods of the small hands.
- 34 jewels are modelled of the 108 published.
- The gongs' pitches are ours; none is published.
- The engraving on the case and the pushers is left out.
- The order of removal is an estimate; that each part comes out freely is not checked.
- The calendar follows the Julian rule, as the mechanism would: on 1 March 2100 the date needs its corrector.
