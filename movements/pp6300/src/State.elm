module State exposing
    ( Crown(..)
    , Side(..)
    , State
    , StrikeKind(..)
    , StrikeMode(..)
    , Striking
    , advance
    , date
    , detent
    , initial
    , secondsOfDay
    )

{-| Everything that moves the watch. Poses are pure functions of this.
-}

import Civil exposing (Date)


type StrikeMode
    = Grande
    | Petite
    | Silent


{-| Crown positions R, A and H.
-}
type Crown
    = Winding
    | AlarmSetting
    | HandSetting


type Side
    = TimeSide
    | CalendarSide


type StrikeKind
    = Sonnerie
    | Repeater
    | AlarmStrike
    | DateRepeat


{-| A strike in progress: what it strikes and how long it has run.
-}
type alias Striking =
    { kind : StrikeKind, elapsed : Float }


type alias State =
    { seconds : Float -- local civil time, see Civil
    , zoneHours : Int -- second time zone, hours ahead
    , mode : StrikeMode
    , isolated : Bool
    , alarm : { armed : Bool, minutes : Int } -- set time, minutes after midnight
    , reserve : { going : Float, strike : Float } -- 0 empty, 1 full
    , crown : Crown
    , side : Side -- the side asked for
    , turn : Float -- the case on its way: 0 time side up, 1 calendar side up
    , striking : Maybe Striking
    , slide : Maybe Float -- the strike slide between its detents: -1 silence, 0 grande, 1 petite
    }


initial : Float -> State
initial seconds =
    { seconds = seconds
    , zoneHours = 0
    , mode = Petite
    , isolated = False
    , alarm = { armed = False, minutes = 7 * 60 }
    , reserve = { going = 0.75, strike = 0.75 }
    , crown = Winding
    , side = TimeSide
    , turn = 0
    , striking = Nothing
    , slide = Nothing
    }


date : State -> Date
date state =
    Civil.date (floor (state.seconds / 86400))


secondsOfDay : State -> Float
secondsOfDay state =
    state.seconds - 86400 * toFloat (floor (state.seconds / 86400))


{-| Run the watch for `watch` of its own seconds while `real` seconds pass.
The case turns over in real time.
-}
advance : { real : Float, watch : Float } -> State -> State
advance d state =
    let
        target =
            if state.side == TimeSide then
                0

            else
                1

        swing =
            d.real / 0.9
    in
    { state
        | seconds = state.seconds + d.watch
        , turn = state.turn + clamp -swing swing (target - state.turn)
        , striking = Maybe.map (\s -> { s | elapsed = s.elapsed + d.watch }) state.striking
        , slide = Maybe.andThen (travel (d.real / 0.35) state.mode) state.slide
    }


{-| The strike slide on its way to the mode's detent, at most `step` of it; none
once it is there.
-}
travel : Float -> StrikeMode -> Float -> Maybe Float
travel step mode from =
    let
        to =
            detent mode

        next =
            from + clamp -step step (to - from)
    in
    if next == to then
        Nothing

    else
        Just next


{-| Where the slide rests in each mode: -1 silence, 0 grande, 1 petite.
-}
detent : StrikeMode -> Float
detent mode =
    case mode of
        Silent ->
            -1

        Grande ->
            0

        Petite ->
            1
