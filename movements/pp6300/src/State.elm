module State exposing
    ( Corrector(..)
    , Crown(..)
    , Press
    , Push
    , Setting
    , Side(..)
    , State
    , StrikeKind(..)
    , StrikeMode(..)
    , Striking
    , advance
    , date
    , detent
    , initial
    , pushSeconds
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


{-| The calendar's correctors on the flanks of the case.
-}
type Corrector
    = DayCorrector
    | DateCorrector
    | MonthCorrector
    | MoonCorrector
    | YearForward
    | YearBack


{-| What the calendar read on a day number (days since 1970) when it was last
set. It runs on from there by its own rules, which are not the civil ones in

1.  `moon` is the tooth of the 59-tooth moon disc.

-}
type alias Setting =
    { day : Int, weekday : Int, date : Int, month : Int, year : Int, moon : Int }


{-| A corrector being pressed, and the setting before it.
-}
type alias Press =
    { corrector : Corrector, elapsed : Float, before : Setting }


{-| A strike in progress: what it strikes and how long it has run.
-}
type alias Striking =
    { kind : StrikeKind, elapsed : Float }


{-| A press of the + or - pusher, and the real seconds since it began. The
hours are counted in `zoneHours` from the start.
-}
type alias Push =
    { ahead : Bool, elapsed : Float }


{-| How long a press takes.
-}
pushSeconds : Float
pushSeconds =
    0.6


type alias State =
    { seconds : Float -- local civil time, see Civil
    , zoneHours : Int -- second time zone, hours ahead
    , push : Maybe Push -- a second-zone pusher on its way
    , setting : Float -- seconds the hands have been set ahead of the train
    , mode : StrikeMode
    , isolated : Bool
    , alarm : { armed : Bool, minutes : Int } -- set time, minutes after midnight
    , reserve : { going : Float, strike : Float } -- 0 empty, 1 full
    , crown : Crown
    , side : Side -- the side asked for
    , turn : Float -- the case on its way: 0 time side up, 1 calendar side up
    , striking : Maybe Striking
    , calendar : Setting
    , press : Maybe Press
    , slide : Maybe Float -- the strike slide between its detents: -1 silence, 0 grande, 1 petite
    , winding : { way : Int, strike : Float } -- the side wound last, 1 going and -1 strike; turns wound on the strike ratchet
    }


initial : Float -> State
initial seconds =
    { seconds = seconds
    , zoneHours = 0
    , push = Nothing
    , setting = 0
    , mode = Petite
    , isolated = False
    , alarm = { armed = False, minutes = 7 * 60 }
    , reserve = { going = 0.75, strike = 0.75 }
    , crown = Winding
    , side = TimeSide
    , turn = 0
    , striking = Nothing
    , calendar = setTrue seconds
    , press = Nothing
    , slide = Nothing
    , winding = { way = 1, strike = 0 }
    }


{-| A calendar set right at a moment of civil time. A new moon fell on
2000-01-06 at 18:14; the disc has 59 teeth for two lunations.
-}
setTrue : Float -> Setting
setTrue seconds =
    let
        day =
            floor (seconds / 86400)

        d =
            Civil.date day

        age =
            (seconds / 86400 - 10962.76) / 29.530589
    in
    { day = day
    , weekday = Civil.weekday day
    , date = d.day
    , month = d.month
    , year = d.year
    , moon = modBy 59 (round (age * 29.5))
    }


date : State -> Date
date state =
    Civil.date (floor (state.seconds / 86400))


secondsOfDay : State -> Float
secondsOfDay state =
    state.seconds - 86400 * toFloat (floor (state.seconds / 86400))


{-| Seconds the watch runs from fully wound: 72 hours, as published.
-}
fullyWound : Float
fullyWound =
    72 * 3600


{-| Run the watch for `watch` of its own seconds while `real` seconds pass.
The case turns over in real time. The hands stop when the barrels have run down.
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

        reserve =
            state.reserve

        run =
            min d.watch (reserve.going * fullyWound)
    in
    { state
        | seconds = state.seconds + run
        , reserve = { reserve | going = reserve.going - run / fullyWound }
        , turn = state.turn + clamp -swing swing (target - state.turn)
        , push =
            state.push
                |> Maybe.map (\p -> { p | elapsed = p.elapsed + d.real })
                |> Maybe.andThen
                    (\p ->
                        if p.elapsed < pushSeconds then
                            Just p

                        else
                            Nothing
                    )
        , striking = Maybe.map (\s -> { s | elapsed = s.elapsed + d.watch }) state.striking
        , slide = Maybe.andThen (travel (d.real / 0.35) state.mode) state.slide
        , press = Maybe.map (\p -> { p | elapsed = p.elapsed + d.real }) state.press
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
