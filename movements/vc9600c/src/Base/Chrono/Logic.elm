module Base.Chrono.Logic exposing (Main(..), byMain, bySplit, columnStep, counterDegrees, main_, push, splitHeld, splitStep)

{-| The states of the chronograph, read from `State`.

The chronograph column wheel has three positions (reset, running, stopped), one push each. The split column wheel
has two (free, held).

While `State.press` says a pusher has just been worked, the parts travel from the state before to the state after.
A start or reset push is taken to step reset, running, stopped in turn, as one pusher does.

-}

import Model exposing (State)


type Main
    = Reset
    | Running
    | Stopped


main_ : State -> Main
main_ s =
    if s.chronoOn then
        Running

    else if s.chrono > 0 then
        Stopped

    else
        Reset


splitHeld : State -> Bool
splitHeld s =
    s.split /= Nothing


{-| How far a push of `button` has gone, from 0 to 1; 1 when there is none.
-}
progress : String -> State -> Float
progress button s =
    case s.press of
        Just p ->
            if p.button == button then
                clamp 0 1 (p.seconds / 0.3)

            else
                1

        Nothing ->
            1


{-| The state before the last push. A chronograph that has already run a while was not just started: the push
was a reset that the running chronograph blocks.
-}
previous : State -> Main
previous s =
    case main_ s of
        Reset ->
            Stopped

        Running ->
            if s.chrono < 0.5 then
                Reset

            else
                Running

        Stopped ->
            Running


mix : Float -> Float -> Float -> Float
mix from to u =
    from + (to - from) * u


{-| A position that depends on the chronograph column wheel.
-}
byMain : (Main -> Float) -> State -> Float
byMain at s =
    mix (at (previous s)) (at (main_ s)) (progress "start" s)


bySplit : (Bool -> Float) -> State -> Float
bySplit at s =
    mix (at (not (splitHeld s))) (at (splitHeld s)) (progress "split" s)


{-| Angle of the chronograph column wheel: a third of a column forward at each push.
-}
columnStep : State -> Float
columnStep s =
    let
        target =
            case main_ s of
                Reset ->
                    0

                Running ->
                    1

                Stopped ->
                    2

        stepped =
            if previous s == main_ s then
                0

            else
                1 - progress "start" s
    in
    degrees 20 * (target - stepped)


splitStep : State -> Float
splitStep s =
    degrees 22.5
        * ((if splitHeld s then
                1

            else
                0
           )
            - (1 - progress "split" s)
          )


{-| How far a pusher's lever is in, from 0 to 1.
-}
push : String -> State -> Float
push button s =
    case s.press of
        Just p ->
            if p.button == button then
                sin (pi * clamp 0 1 (p.seconds / 0.4))

            else
                0

        Nothing ->
            0


{-| What the minute counter wheel shows: it holds, then is stepped one minute on by the finger during the last
second of each minute. It agrees with `Show.counter` at every whole minute.
-}
counterDegrees : Float -> Float
counterDegrees seconds =
    let
        minutes =
            toFloat (floor (seconds / 60))
    in
    6 * (minutes + max 0 (seconds - 60 * minutes - 59))
