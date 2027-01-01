# The minute repeater

`Base.Strike`, after the seven patents summarised in `PATENTS.md` sections 1 to 7. Positions, sizes, tooth numbers
of the train, angles and speeds are inferred unless marked.

## What follows the patents

One shaft with striking spring, ratchet, hour piece (12 teeth), quarter piece (four tooth planes), minute piece
(14 teeth, 15 bases), hook and two-radius flange; release lever with winding rack; hour, quarter and minute
feelers; surprise with meander spring; latch; hours-only isolation lever and selector with inclined slot; four
hammers with two springs and two stops each; four rectangular gongs from one holder; silent centrifugal governor.
Photo: the back hammer at (-12.4, 9.2), gold weights (reported), the slide at 139 degrees and the H/M selector at 228.

## Motion

All from `State.strike`. The shaft angle is the clock of the mechanism: slide in (0.5 s), racks fall, then the
spring turns the shaft back at 15 degrees a second. A tooth lifts a pallet and lets go at a fixed piece angle;
`blows` is the list of those instants, plus 0.04 s of flight. Hours (hammer 4), quarters (changes 4-5-1, their
tails for one and two quarters), minutes (hammer 1). 12:59 takes 23 s. Snail steps are computed from the beak's
path; the test reads them back from the outlines for all 720 minutes.

## Pallets and hook

A pallet's angle comes from the tooth: the least lift at which the nib is outside the tooth's profile, so the blow
list's release is where the tooth's cliff clears the raised nib. Before the spring takes over, the raised hammers
hold the pallets clear while they fold back. The hook is lifted by whichever is higher, the flange under its tail
pin or the ratchet base under its tip. `node cad/motion.mjs --only strike` checks the whole strike.

## Room

Hammers 1 and 4 stand where their arbors and head columns miss the chronograph's levers: hammer 1 at radius 13 and
204.5 degrees, hammer 4 at 12.6 and 142.5 degrees with its head at 15.2. Their back arms lie at z 2.35 to 2.67. The
train runs from the shaft down past hammer 1, not through the jewels seen in the pictures, which here lie under the
third wheel.

Every arbor and spring foot has its bearing in a plate, boss or stud. The spring feet stand beside their arms, clear of
the arbors' jewels. Hammer 2's striking spring and hammer 3's return spring run from the head's side, to keep their
feet out of the slot for hammer 1 and out of the sweep of the shaft's pieces. Back heads stand on thin posts that pass
the chronograph's levers. The all-or-nothing lever pivots at (-11.6, -6.9), below the arbors of hammers 1 and 2.

## Chosen here, not known

- Hours sit on the lowest gong and minutes on the highest. The Westminster rack order is unchecked against a
  recording.
- The hook takes up the minutes as a ratchet. The shaft runs past home by the minutes' angle so that the minute
  piece gets home, and the quarter spring brings it back.
- Pallets fold aside while the pieces fall, and the hammers stand raised as they fold back.
- The gong arc ends in the struck straight length, a radial line beside the hammer's arm. The patent puts the
  straight length between heel and arc.

## Known differences

- With no quarters the shaft runs silently to the minute teeth (up to 7 s).
- The slide on the case moves the bell crank through a passage in the case middle, whose shape is inferred.
  The peg of the H/M selector stands in a notch of its carriage.
- The train turns only during the strike and snaps back to its rest angle at the end.
- Strip springs do not bend; the striking spring does not uncoil. No crown lock.
