module Keyless.Turn exposing (correct, crown, press, setHands)

{-| What turning the crown does in each of its positions.
-}

import Calendar.Mechanism as Mechanism
import Keyless.Plan as Plan
import State exposing (Corrector, Crown(..), State)


{-| Turn the crown by so many turns, clockwise seen from its end.
-}
crown : Float -> State -> State
crown turns state =
    case state.crown of
        Winding ->
            wind turns state

        AlarmSetting ->
            let
                alarm =
                    state.alarm
            in
            { state | alarm = { alarm | minutes = modBy 1440 (alarm.minutes + round (turns * Plan.minutesPerCrownTurn)) } }

        HandSetting ->
            let
                by =
                    turns * Plan.hoursPerCrownTurn * 3600
            in
            -- The hands' time and, against the train, what they were set by.
            { state | seconds = state.seconds + by, setting = state.setting + by }


{-| Move the hands by so many seconds with the crown in H.
-}
setHands : Float -> State -> State
setHands seconds state =
    if state.crown == HandSetting then
        crown (seconds / 3600 / Plan.hoursPerCrownTurn) state

    else
        state


{-| Clockwise winds the going barrels, counterclockwise the strike's. A full
barrel takes no more.
-}
wind : Float -> State -> State
wind turns state =
    let
        reserve =
            state.reserve

        ratchet =
            abs turns * Plan.windingRatio

        winding =
            state.winding
    in
    if turns > 0 then
        { state
            | reserve = { reserve | going = min 1 (reserve.going + ratchet / Plan.goingTurns) }
            , winding = { winding | way = 1 }
        }

    else if turns < 0 then
        let
            gained =
                min (1 - reserve.strike) (abs turns * Plan.strikeWindingRatio / Plan.strikeTurns)
        in
        { state
            | reserve = { reserve | strike = reserve.strike + gained }
            , winding = { way = -1, strike = winding.strike + gained * Plan.strikeTurns }
        }

    else
        state


{-| How far the repeater's push rod and the finger it drives are in, for the
release's press from 0 to 1. The finger stays against the pin of the repeater
lever, which comes in along an arc.
-}
press : Float -> Float
press p =
    0.325 * p + 0.35 - sqrt (0.35 ^ 2 - (0.26 * p) ^ 2)


{-| The stylus in a corrector: the calendar reads one step on from what it read,
and the levers take a moment to go in and out.
-}
correct : Corrector -> State -> State
correct which state =
    let
        today =
            floor (state.seconds / 86400)

        reading =
            Mechanism.correct which (Mechanism.settle Mechanism.cams state.calendar today)
    in
    { state
        | calendar = Mechanism.rest today reading
        , press = Just { corrector = which, elapsed = 0, before = state.calendar }
    }
