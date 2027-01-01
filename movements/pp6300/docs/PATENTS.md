# Calibre 300 (refs. 5175, 6300): what the patents teach

Evidence classes used below: **patent** (a patent says or draws it), **official**
(Patek Philippe release or manual), **inferred** (our reading or design).
A patent shows one embodiment; it does not prove the production part.

Use by calibre 300: **stated** (Patek says so), **likely** (matches Patek's own
description, no number given by Patek), **not used / unknown**.

## mechanisms.json

A summary of the sections below for tools.

- `patents`: number, title, dates, URL, `use` (`stated`, `likely`, `unknown`, `no`).
- `mechanisms`: `id`, `patent` (number or null), `evidence` (`patent`,
  `official`, `inferred`).
  - `parts`: `ref` (the patent's reference number as a string, or our own name
    when there is no patent), `name`, optional `teeth`, `steps`, `note`.
  - `connections`: `from` and `to` (a `ref` of the same mechanism), `kind`
    (`gear`, `rack`, `lever`, `cam`, `clutch`), optional `note`. `lever` covers
    pins, pawls, jumpers and hooks; `clutch` covers anything that couples,
    isolates or blocks.
  - `states`: named resting configurations.
  - `sequence`: ordered steps in plain words, naming refs in parentheses.
- `figureLayouts`: axis positions read from one figure, in pixels of the page
  rendered at 150 dpi (x right, y down, `rotated` if the sheet was turned 90°
  clockwise first). Only ratios and angles mean anything; patents give no scale.
  Read by eye, about ±5 px.

All mechanisms are flat: every pivot is perpendicular to the plate, and parts
move in planes parallel to the dial, stacked in layers. The patents do not give
layer heights unless noted.

## Overview

| Function (5175 release)                     | Document                          | Use                |
| ------------------------------------------- | --------------------------------- | ------------------ |
| Selection of strikework mode                | CH 706 080 B1                     | stated             |
| Isolation of the grande sonnerie in silence | CH 704 950 B1                     | stated             |
| Alarm with time strike                      | CH 703 635 B1 (and CH 703 615 B1) | likely             |
| Four-digit year display                     | CH 708 001 A2/B1                  | likely             |
| Date repeater                               | not found                         | unknown            |
| Reversible case                             | not found                         | unknown            |
| Strikework differential                     | not patented (official)           | —                  |
| Jumping seconds (ref. 6301 only)            | CH 707 181 A2/B1                  | not in calibre 300 |

The 6301P release (2020) gives the two numbers marked "stated" and says both
were developed for the Grandmaster Chime. It names no other number.

## 1. Strike-mode selection — CH 706 080 B1

- Title: Pièce d'horlogerie comportant un mécanisme de sonnerie. Inventors L.
  Punzi, C. Fague. Filed 2008-02-26, published 2013-08-15.
- URL: <https://patents.google.com/patent/CH706080B1/fr>
- Use: stated. The figures are shared with CH 704 950 (section 2).

Parts (patent numbers): case 1, plate 2; nut 3 on the cannon pinion 4 with four
lifts 5; trigger rocker 8 (pivot 9, arm 10, return spring 11); pawl 13 (pivot
14, arm 15, pin 16, beak 17, spring 19, stop pin 18) on the trigger ratchet 6 of
the strike arbor ("fusée") 7; trigger lift 22 (pivot 22a, nose 25) tied to the
rocker by the elastic link 23, bearing faces 21/24; hour rocker 26 (pivot 27,
feeler 28, rack 32, spring 34, stop pin 35); hour snail 29 on hour star 30 with
jumper 31; rack pinion 33; quarter snail 85 with button 86; slider C; control
lever 36 (pivot 37, rack 38); toothed disc 40 (sector 39) carrying cam 41
(notches 42 petite, 43 grande, 44 silence; hour lift 46; isolation lift 64) and
cam 60; jumper 45; hour stop rocker 48 (beak 47, pivot 49, spring 50, stop face
51, ramp 87); indicator hand 53 on pinion 54, driven by lever 57 (pivot 58,
sector 56, feeler 59 on cam 60); manual pusher P, lever 70 (pivot 71), manual
trigger rocker 73 (pivot 74, spring 77) with pawl 78 and pin 82.

What moves what:

1. Running: a lift 5 of the nut 3 meets nose 25, turns rocker 8
   counter-clockwise, then lets it drop under spring 11. On the drop, beak 17
   turns ratchet 6 and releases the strike. Four lifts: one drop per quarter.
2. The hour rocker 26 falls until feeler 28 meets snail 29; rack 32 on pinion 33
   sets the number of hour blows.
3. Slider C moves lever 36; rack 38 turns disc 40 with both cams; jumper 45
   holds one of three positions.
4. Petite sonnerie: beak 47 drops off lift 46, face 51 stands in the path of pin
   35, so the hour rocker cannot fall during quarters 1 to 3. In the fourth
   quarter, button 86 meets ramp 87 and pushes the stop away: the full hour
   strikes the hours.
5. Grande sonnerie: lift 46 holds face 51 clear; hours strike every quarter.
6. Indicator: cam 60 has three radii; lever 57 turns hand 53 to S, G or P.
7. Repeat on demand: P moves 70, then 73; pawl 78 turns ratchet 6, and pin 82
   moves stop rocker 48 out of the way, so a repeat strikes hours in every mode,
   silence included.

Drawing (Figs. 1–7, plan view of the dial side of the plate, **patent**):

- One slider with three positions; grande and petite are neighbours, silence is
  at one end (**patent**, text). The 6300 manual puts grande in the middle,
  petite toward 12 and silence toward 6 (**official**), which agrees.
- Counted in Fig. 4: hour star 30 has 12 points; snail 29 has 12 levels (text);
  rack pinion 33 has 23 teeth (count and angular spectrum agree); nut 3 has 4
  lifts; rack 32 has roughly 21 teeth (±2, partly hidden by the pinion).
- Axis positions: `figureLayouts` "CH706080-fig4".

Open: the quarter piece and the quarter and minute racks are not drawn; no
dimensions; hammers, train and governor are outside the drawing.

## 2. Isolation in silence — CH 704 950 B1

- Title: Pièce d'horlogerie comportant un mécanisme de sonnerie. Inventors L.
  Punzi, C. Fague. Filed 2008-02-26, published 2012-11-30.
- URL: <https://patents.google.com/patent/CH704950B1/fr>
- Use: stated.

Parts added to section 1: isolation rocker 61 (pivot 62, feeler 63, pusher 65,
spring 66, rest pin 67), driven by lift 64 of cam 41.

Sequence on selecting silence: lift 64 pushes feeler 63; rocker 61 turns
counter-clockwise; pusher 65 presses pawl pin 16; the pawl first leaves ratchet
6, then stops on pin 18 and carries rocker 8 with it until nose 25 is out of the
reach of the nut. The elastic link 23 keeps lift 22 following. The hour stop
rocker is left where its ramp 87 misses button 86. So nothing on the cannon
pinion touches the strikework in silence: the going train loses no energy there
(**patent**; the release says the same, **official**).

Open: as in section 1.

## 3. Alarm that strikes the time — CH 703 635 B1

- Title: Pièce d'horlogerie munie d'un mécanisme de sonnerie ou de répétition et
  d'un mécanisme d'alarme. Inventors C. Fague, L. Punzi, P. Barat. Filed
  2011-08-04, priority 2010-08-18, published 2016-04-29.
- URL: <https://patents.google.com/patent/CH703635B1/fr>
- Earlier sister: CH 703 615 B1 (filed 2010-08-18),
  <https://patents.google.com/patent/CH703615B1/fr>; not read.
- Use: likely.

The base is an ordinary minute repeater (**patent**, "entirely traditional"):
governor pinion 1 (anchor or inertia wheel, not drawn); strike arbor 2; hour
ratchet 4; hour rack 5 (sector 5a on rack pinion 6, feeler 5b on hour snail 7);
quarter piece 8 (feeler 8a on quarter snail 14 on the cannon pinion 15; two
series of three teeth, 9 for the high hammer and 10 for the low one; inner teeth
11); quarter finger 12; hour star 16; minute hook 17; minute piece 18 (feeler
18a on minute snail 22, teeth 19/21 on lifter 20); trigger button 23.

Alarm parts: trigger wheel 24 (one turn per 24 h) driven from hour wheel 25;
stop cam 26 (notch 26a) and trigger cam 27 (notch 27a) turned by wheel 24
through pin 28 in hole 29; trigger rocker 30 (finger 31 on flag 32 with ON/OFF
legend 33 in window 34 of dial 35; tooth 36 on cam 27; retaining pin 65,
jumper 62); control rocker 37, push button 38; stop rocker 41 (arms 42, 43, leaf
spring 44); gear-train blocking rocker 45 (pin 46, spring 47) which carries the
small strike train; holding pins 8b, 12a, 18b on the repeater pieces and the
rocker's arms 66, 69, 70, 71; rewind pin 72.

Setting train (Figs. 4, 5): idler 48, differential 50 (carrier wheel 49, planet
53 = wheels 53a/53b, input 51a/51b carrying the alarm hand 54, output 52a/52b
driving wheel 24), scale 55; crown 56, stem 58, idlers 59, 60, 61, sliding
pinion 82, levers 80–88. Running, input 51 is held by friction and the hour
wheel turns wheel 24; setting, wheel 49 is held by the hour wheel and the crown
turns the input, moving hand and trigger cam together. The crown has three
positions; the middle one sets the alarm.

Second embodiment (the one that matches the watch): secondary trigger rocker 73
(arms 74, 76; slot 75 on pin 70; finger 77) and a four-notch nut 78 (notches 79)
on the cannon pinion at minutes 14, 29, 44 and 59. Alarm times are in
quarter-hour steps.

Sequence (second embodiment):

1. Off: rocker 30 at rest, minute-piece hook 67 holds pin 46, train blocked.
2. Button 38 puts rocker 30 in its middle position (flag shows ON). The repeater
   is released but its pieces are caught by 30 before their feelers reach the
   snails; the train stays blocked by spring 44. No repeat and no sonnerie can
   be triggered while armed.
3. A few minutes before (2 to 10), tooth 36 reaches notch 27a; finger 77 keeps
   rocker 30 in the middle position.
4. One minute before the set quarter, finger 77 drops into a notch 79; rocker 30
   falls to its low position and the pieces drop onto snails 7, 14, 22. Its
   impulse lets arm 42 fall into notch 26a, which frees the train.
5. The train strikes and rewinds the pieces as a minute repeater. Pin 72 on the
   minute piece lifts rocker 30 back to rest; hook 67 blocks the train again.

Why one minute (or two) early: at mm:14, :29, :44, :59 the strike carries the
most minute blows, the longest alarm (**patent**).

Differences from the watch (**official**, 6300 manual): it strikes **two**
minutes before the quarter (set 8:45, it strikes 8:43: 8 hours, 2 quarter
triples, 13 minutes), the alarm must be set 30 minutes to 22 hours ahead, and
the button is at 2 o'clock. The patent's notch positions must therefore be moved
to minutes 13, 28, 43, 58 (**inferred**). The patent draws a plain repeater, not
the three-hammer grande sonnerie of the watch.

Drawing (**patent**): wheel counts from the angular spectrum of Fig. 4a: hour
wheel 25 72, idler 48 25, carrier 49 72, trigger wheel 24 84; setting idlers 61,
60, 59, 88 about 43, 21, 32, 21 (±1). 25 → 48 → 49 centre distances agree with
one module, so the carrier turns with the hour wheel, twice a day. Fig. 8: quarter
snail of 4 levels, minute snail of 4 arms of 15 levels, nut with 4 notches.

Open: planet and output tooth counts (hidden in the stack); notch shapes with
dimensions; how the sonnerie rocker of sections 1 and 2 is inhibited when armed;
the number of hammers and gongs used.

## 4. Four-digit year — CH 708 001 A2 (granted B1)

- Title: Mécanisme de quantième perpétuel comportant un affichage du millésime.
  Inventors C. Fague, L. Punzi. Filed 2013-04-30; A2 2014-10-31; B1 2017-08-31.
- URL: <https://patents.google.com/patent/CH708001A2/fr>
- Use: likely. The slow change during the afternoon or evening before the new
  year, and "+"/"−" correctors, agree with the 6300 manual.

Calendar base (instantaneous perpetual, after Humbert, _Les montres
calendrier modernes_): 24-hour wheel 1; snail cam 2 loose on it, driven by a pin
in an arc slot, with day finger 2.1 and roller 5; trigger rocker 3 (roller 3.1,
spring 4) and its extension 3.2; grand-lever control 6 (pin 6.1); grand lever 7
(click 7.1, feeler 7.2 on the month cam, click 7.3); date idler 8 (cam 8.1,
jumper 8.2, spring 8.3); date star 9 with cam 9.1; month lever 10 (feeler 10.1
on 9.1, click 10.2); month star 11 (jumper 11.4, spring 11.5) with month cam
11.1 (gap 11.2 for February); four-year cam 12 (two high lands 12.1, two low
12.2) with pinion 13.

Year parts: year cam 14 (hollow 14.1 = December) on the month star; second date
cam 15 (notch 15.1 = day 31) on the date star; first year lever 16 (feelers
16.1, 16.2, pin 16.3, spring 16.4, high 16.5); second year lever 17 (beak 17.1,
pin 17.2, stop 17.3); year lever 18 (slot 18.1, end 18.2); driving click 19 on
3.2 (pin 19.1, pivot 19.2, two-position spring 19.3, fixed stop 19.4, opening
3.4); year star 20 (8 teeth, jumper 20.1); wheel 21; wheel-and-pinion 22; wheel
23; year wheel 24 (10 teeth 25, one thicker, 25′); disc pairs 26 units (pinion 30) inside 27 tens (pinion 30.1), and 29 thousands (30.6) inside 28 hundreds
(30.4); idlers 30.2, 30.3, 30.5; jumpers 30.7–30.10 with springs 30.11–30.14;
isolator 31 (31.1–31.3) with control 32; correctors 33 (forward) and 34
(backward) with clicks 35, 36 on stars 37, 38 and pinion 39 meshing wheel 23;
date corrector 40/41 (roller 42); month corrector 43/46; weekday star 50,
corrector 51, lever 52, jumper 53.

Year step, once a year:

1. December: feeler 16.1 drops into 14.1, so lever 17 may approach cam 15.
2. 31 December: beak 17.1 drops into 15.1; lever 18 pushes click 19 to its
   active position.
3. That afternoon, while rocker 3 **rises** on cam 2 (slowly), click 19 takes
   year star 20 a quarter turn; stop 19.4 then puts the click back to idle.
4. 20 → 21 → 22 → 23 → 24: wheel 24 advances one of its 10 teeth. It turns units
   pinion 30 one step and four-year pinion 13 one step.
5. The thick tooth 25′ alone reaches tens pinion 30.1: tens step once per turn of 24. 30.1 → 30.2 → 30.3, whose thick tooth steps hundreds pinion 30.4; the
   same through 30.5 for the thousands.
6. At midnight the rocker falls (instantaneous jump of weekday, date, month). At
   the end of the fall, arm 3.5 lets isolator 31 go; until then it held levers
   16 and 17 clear so that the stars can turn freely.

The leap cycle follows the **year** (pinion 13), not the month star, so the year
correctors keep the February length right.

Drawing (**patent**, counted in Figs. 1 and 5; teeth from the angular spectrum):

- 20: 8; 21: 12; wheel of 22: 14; 23: 15; 39: 10; 24: 10; 13: 8; date star 9:
  31; date idler 8: 31; month star 11: 12; wheel 1 fine-toothed, not counted.
- Centre distances of 20–21, 23–24, 23–39, 24–13 and 24–30 all fit one module
  within 4 %. 22–23 fits only with a hidden pinion of **7** on 22
  (**inferred**); 7 is also what the ratio needs: quarter turn of 20 = 2 teeth →
  1/7 turn of 22 → 1 tooth of 23 → 1 tooth of 24.
- Digits: two tangent disc pairs, the middle two digits adjacent, one window.
- Cam 12 turns once in 8 years (text), one eighth per year.
- Axis positions: `figureLayouts` "CH708001-fig5" and "CH708001-fig1".

Open: dimensions and layer order; no century correction (2100 needs the
correctors); how the digits are oriented on the production discs; the 24-hour
and date drives to the other face.

## 5. Date repeater — patent not found

Number unknown. Patek names Thierry Stern as inventor (**official**). Searches
for Patek Philippe documents with this subject found none.

Known (**official**): a pusher in the case flank triggers it; it reads the date
of the perpetual calendar; each ten days is a high-low double blow, each
remaining day one high blow (23 = two doubles, then three singles); the blows
come from the strikework barrels through a differential that feeds two strike
mechanisms, one for sonnerie, repeater and alarm, one for the date repeater;
it does not start while another strike runs or while the alarm is armed.

Proposed model (**inferred** throughout): on the date star (31 teeth), a tens
snail of 4 levels (0–3) and a units snail of 10 levels (0–9) indexed over 31
days; two feelers drop at the pusher; a tens piece lifts the high and low
hammers in pairs, a units piece the high hammer; rewound by its own strike
arbor, sharing the governor. The instantaneous calendar guarantees that the
snails are never between two dates.

## 6. Reversible case and differential

- Case: no patent found. **Official**: rotating and latching devices in the
  lugs, turning about the 12–6 axis, locking in two positions; 214 parts; 47.4 mm
  across, 16.1 mm thick. The mechanism itself is unknown here.
- Differential: not patented. **Official**: 7.2 mm across, 19 parts, including an
  11-part ball bearing with 7 balls of 0.3 mm; carries over 1700 g·mm; sits
  between the two strikework barrels and the two strike mechanisms.

## 7. Ref. 6301 and neighbours (context)

- The 6301P (GS 36-750 PS IRM, 703 parts, 37 × 7.5 mm, **official**) is derived
  from calibre 300 and uses CH 704 950 and CH 706 080. Its release confirms the
  strike: hours on the low gong; a quarter is a high-low-medium triple, repeated
  1, 2 or 3 times; minutes on the high gong; 1056 blows in 24 h of grande
  sonnerie. Arithmetic check: 2 × Σ(4h + 18) for h = 1…12 = 1056, so each hour
  is repeated at every quarter.
- CH 707 181 (M. Schenk, D. Vuillemin, filed 2012-11-14),
  <https://patents.google.com/patent/CH707181A2/fr>: jumping seconds. A sprung
  rocker 7 carrying idler 8 between running wheel 4 and jumping wheel 6; its stop
  finger 11 holds wolf-tooth wheel 12 (pinion 13) and is pushed out once a
  second; wheel 6 then jumps 6°. Not part of calibre 300.
- CH 689 337 A5 (D. Faoro, filed 1996),
  <https://patents.google.com/patent/CH689337A5/fr>: Patek carillon with four
  quarter pieces and a minute repeater (summary only, drawings not studied).
- CH 709 069 (M. Cretegny, filed 2013),
  <https://patents.google.com/patent/CH709069A2/fr>: hour snail follows a
  time-zone hand set forward. The 6300 pushers move only the second-zone hand, so
  it is not needed (**inferred**).
- EP 2 160 659 (D. Faoro, L. Punzi): drive of the grand lever of an
  instantaneous perpetual calendar, the family of the cam 2 above; not studied
  beyond its title page.

## Not found

- Patent numbers of the date repeater and of the reversible case.
- Any Patek patent on the governor or the all-or-nothing piece (secondary
  sources date Patek's silent governor to the 1980s, without a number).
- Any patent drawing of the watch's three-hammer sonnerie train, quarter pieces,
  barrels, winding, differential or hammer layout.
- Searched: Google Patents pages, the EPO publication server and linked data
  (applicant list), the USPTO document server, Patek releases and manuals.
  Espacenet refused automated access and was not used.
