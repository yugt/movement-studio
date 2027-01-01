module Alarm.Plan exposing
    ( early
    , release
    , run
    , set
    , settle
    , toggle
    )

{-| What the alarm does to the state. It is set in quarter hours and lets the
strikework go two minutes before the quarter (the owner's manual), which then
sounds the time the snails show at that moment.
-}

import State exposing (State, StrikeKind(..))


{-| Seconds before the set quarter.
-}
early : Float
early =
    120


{-| Seconds after midnight at which the set alarm lets go.
-}
release : State -> Float
release state =
    let
        s =
            toFloat state.alarm.minutes * 60 - early
    in
    if s < 0 then
        s + 86400

    else
        s


{-| Move the set time by quarter hours. Not while the bell window is red.
-}
set : Int -> State -> State
set quarters state =
    let
        alarm =
            state.alarm
    in
    if alarm.armed then
        state

    else
        { state | alarm = { alarm | minutes = modBy 1440 (15 * round (toFloat alarm.minutes / 15) + 15 * quarters) } }


{-| The pusher at 2 o'clock arms; pulling the crown to disarm is the same
switch the other way. A ringing alarm is not cut short.
-}
toggle : State -> State
toggle state =
    let
        alarm =
            state.alarm
    in
    if ringing state then
        state

    else
        { state | alarm = { alarm | armed = not alarm.armed } }


ringing : State -> Bool
ringing state =
    Maybe.map .kind state.striking == Just AlarmStrike


{-| `run before state`: when the clock has passed the release since `before`,
hand the strikework an alarm strike.
-}
run : Float -> State -> State
run before state =
    let
        day =
            86400 * toFloat (floor (state.seconds / 86400))

        moment =
            List.filter (\t -> before < t && t <= state.seconds)
                [ day + release state, day - 86400 + release state ]
    in
    case moment of
        t :: _ ->
            if state.alarm.armed && state.striking == Nothing && state.seconds - t < 5 then
                { state | striking = Just { kind = AlarmStrike, elapsed = state.seconds - t } }

            else
                state

        [] ->
            state


{-| `settle before after`: once the alarm has sounded, the window turns white.
-}
settle : State -> State -> State
settle before after =
    if ringing before && after.striking == Nothing then
        let
            alarm =
                after.alarm
        in
        { after | alarm = { alarm | armed = False } }

    else
        after
