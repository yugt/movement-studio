module KeylessTest exposing (suite)

{-| What the crown, the correctors and the push rods do, against plain
arithmetic.
-}

import Calendar
import Civil
import Display
import Expect
import Exterior.Case
import Keyless.Plan as Plan
import Keyless.Turn as Turn
import State exposing (Corrector(..), Crown(..), State)
import Test exposing (Test, describe, test)


at : Int -> Int -> Int -> State
at day hour minute =
    State.initial (Civil.seconds { year = 2027, month = 3, day = day, hour = hour, minute = minute, second = 0 })


crowned : Crown -> State -> State
crowned position s =
    { s | crown = position }


{-| The date the calendar's hand stands at, from its angle.
-}
dateShown : State -> Int
dateShown s =
    let
        turn =
            (Calendar.hands s).date / (2 * pi) * 31
    in
    modBy 31 (round turn)


setBy : Float -> State -> State
setBy hours s =
    crowned HandSetting s |> Turn.setHands (hours * 3600)


suite : Test
suite =
    describe "keyless work"
        [ test "setting by hand past midnight moves the calendar with the hands, both ways" <|
            \_ ->
                let
                    evening =
                        at 14 23 0

                    forward =
                        setBy 2 evening

                    back =
                        setBy -2 forward
                in
                ( dateShown evening, dateShown forward, dateShown back )
                    |> Expect.equal ( 14, 15, 14 )
        , test "the hands and the calendar read one clock" <|
            \_ ->
                let
                    s =
                        setBy 5.5 (at 14 23 0)
                in
                ( abs ((Display.fromState s).seconds - State.secondsOfDay s) < 0.2
                , round (s.seconds - (at 14 23 0).seconds)
                , round s.setting
                )
                    |> Expect.equal ( True, 19800, 19800 )
        , test "hands that did not move the calendar would be noticed" <|
            \_ ->
                let
                    s =
                        at 14 23 0
                in
                dateShown { s | seconds = s.seconds + 7200 } |> Expect.notEqual (dateShown s)
        , test "clockwise winds only the going barrels, counterclockwise only the strikework's" <|
            \_ ->
                let
                    s =
                        at 1 10 0

                    right =
                        Turn.crown 3 s

                    left =
                        Turn.crown -3 s

                    gain =
                        3 * Plan.windingRatio
                in
                Expect.all
                    [ \_ -> right.reserve.going |> Expect.within (Expect.Absolute 1.0e-9) (0.75 + gain / 9)
                    , \_ -> right.reserve.strike |> Expect.within (Expect.Absolute 0) 0.75
                    , \_ -> left.reserve.going |> Expect.within (Expect.Absolute 0) 0.75
                    , \_ -> left.reserve.strike |> Expect.within (Expect.Absolute 1.0e-9) (0.75 + 3 * Plan.strikeWindingRatio / 11)
                    , \_ -> (Turn.crown 100 s).reserve.going |> Expect.within (Expect.Absolute 0) 1
                    ]
                    ()
        , test "in A the crown sets the alarm and nothing else" <|
            \_ ->
                let
                    s =
                        crowned AlarmSetting (at 1 10 0)

                    turned =
                        Turn.crown 1 s
                in
                ( turned.alarm.minutes - s.alarm.minutes, turned.reserve == s.reserve, round turned.setting )
                    |> Expect.equal ( 180, True, 0 )
        , test "each corrector advances its own display and goes in and out" <|
            \_ ->
                let
                    s =
                        at 10 10 0

                    pressed which t =
                        let
                            p =
                                Turn.correct which s
                        in
                        { p | press = Maybe.map (\q -> { q | elapsed = t }) p.press }

                    moved which id =
                        Exterior.Case.pose (pressed which 0.4)
                            |> List.filter (\( name, p ) -> name == id && (abs p.x + abs p.y) > 0.05)
                            |> List.length
                in
                Expect.all
                    [ \_ -> dateShown (pressed DateCorrector 1) |> Expect.equal 11
                    , \_ ->
                        [ ( DayCorrector, "corrector-day" )
                        , ( DateCorrector, "corrector-date" )
                        , ( MonthCorrector, "corrector-month" )
                        , ( MoonCorrector, "corrector-moon" )
                        , ( YearForward, "corrector-year-plus" )
                        , ( YearBack, "corrector-year-minus" )
                        ]
                            |> List.filter (\( which, id ) -> moved which id /= 1)
                            |> Expect.equal []
                    ]
                    ()
        ]
