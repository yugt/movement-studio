module StrikeTest exposing (suite)

{-| The strike against plain arithmetic: what the feelers read, what the
hammers are lifted and let go by, and what it costs the barrels. The planted
faults show that each comparison can fail.
-}

import Civil
import Expect
import Layout
import Pose
import State exposing (State, StrikeKind(..), StrikeMode(..))
import Strike
import Strike.Follow as Follow
import Strike.Hammers as Hammers
import Strike.Moment as Moment
import Strike.Plan as Plan exposing (Hammer(..))
import Strike.Snails as Snails
import Strike.Stop as Stop
import Strike.Train as Train
import Test exposing (Test, describe, test)


type alias Time =
    { hour : Int, quarter : Int, minute : Int }


{-| Plain arithmetic: what a clock of twelve hours reads `m` minutes after
twelve.
-}
plain : Int -> Time
plain m =
    { hour = modBy 12 (m // 60 + 11) + 1, quarter = modBy 60 m // 15, minute = modBy 15 m }


day : Float
day =
    Civil.seconds { year = 2026, month = 3, day = 14, hour = 0, minute = 0, second = 0 }


after : StrikeKind -> StrikeMode -> Float -> Float -> State
after kind mode release elapsed =
    let
        state =
            State.initial (day + release + elapsed)
    in
    { state | mode = mode, striking = Just { kind = kind, elapsed = elapsed } }


minutes : List Int
minutes =
    List.range 0 719


modes : List StrikeMode
modes =
    [ Grande, Petite, Silent ]


misread : Float -> List Int
misread late =
    List.concatMap
        (\m ->
            List.filterMap
                (\s ->
                    if Snails.read (toFloat (60 * m) + s + late) == plain m then
                        Nothing

                    else
                        Just m
                )
                [ 0, 30, 55 ]
        )
        minutes


hammers : State -> List Hammer
hammers =
    Strike.blows >> List.map .hammer


repeated : Time -> List Hammer
repeated t =
    List.repeat t.hour Low
        ++ List.concat (List.repeat t.quarter [ High, Low, Middle ])
        ++ List.repeat t.minute High


passing : StrikeMode -> Time -> List Hammer
passing mode t =
    case mode of
        Silent ->
            []

        Grande ->
            repeated { t | minute = 0 }

        Petite ->
            if t.quarter == 0 then
                repeated { t | minute = 0 }

            else
                repeated { t | hour = 0, minute = 0 }


quarterStates : StrikeMode -> List ( Int, State )
quarterStates mode =
    List.map (\q -> ( q, after Sonnerie mode (toFloat (900 * q)) 0.01 )) (List.range 0 95)


{-| The feelers' tips against the snails, once fallen.
-}
touching : Float -> Float -> List Float
touching release early =
    let
        m =
            Moment.at (after Repeater Grande release 0.4)

        seen =
            Snails.outlines release

        of_ rocker piece shapes =
            Follow.gap (Snails.tip rocker (-piece * 12 / toFloat rocker.teeth - early)) shapes
    in
    [ of_ Snails.hourRocker m.hourPiece seen.hour
    , of_ Snails.quarterRocker m.quarterPiece seen.quarter
    , of_ Snails.minuteRocker m.minutePiece seen.minute
    ]


{-| Run a strike through and note when each hammer is let fall by the teeth
under its pin: it has been lifted and is back at rest or past it.
-}
drops : State -> Float -> List ( Hammer, Float )
drops start length =
    let
        step =
            0.01

        release =
            start.seconds - (Maybe.map .elapsed start.striking |> Maybe.withDefault 0)

        at t =
            Hammers.travel (Moment.at { start | seconds = release + t, striking = Maybe.map (\s -> { s | elapsed = t }) start.striking })

        walk i armed found =
            if toFloat i * step > length then
                List.reverse found

            else
                let
                    t =
                        toFloat i * step

                    now =
                        at t
                            |> List.map
                                (\( h, o ) ->
                                    -- Positive while lifted, away from the gong.
                                    ( h, -o.turn / o.strike )
                                )

                    lifted =
                        List.filter (\( _, x ) -> x > 1) now |> List.map Tuple.first

                    fell =
                        List.filter (\h -> List.any (\( g, x ) -> g == h && x < 0.3) now) armed
                in
                walk (i + 1)
                    (lifted ++ List.filter (\h -> not (List.member h fell) && not (List.member h lifted)) armed)
                    (List.foldl (\h list -> ( h, t ) :: list) found fell)
    in
    -- The racks fall first; their teeth only brush the pins aside.
    walk (round (0.45 / step)) [] []


count : Hammer -> List ( Hammer, a ) -> Int
count h =
    List.filter (\( g, _ ) -> g == h) >> List.length


suite : Test
suite =
    describe "Strike"
        [ test "the feelers read every minute of twelve hours, at any moment of it" <|
            \_ -> misread 0 |> List.take 12 |> Expect.equal []
        , test "planted: a snail a minute out is noticed" <|
            \_ -> misread 60 |> List.length |> Expect.greaterThan 2000
        , test "the repeater strikes hours low, quarters high-low-middle, minutes high" <|
            \_ ->
                List.concatMap
                    (\mode ->
                        List.filter
                            (\m -> hammers (after Repeater mode (toFloat (60 * m) + 20) 0.01) /= repeated (plain m))
                            minutes
                    )
                    modes
                    |> List.take 8
                    |> Expect.equal []
        , test "grande strikes the hours at every quarter, petite only on the hour, silence nothing" <|
            \_ ->
                List.concatMap
                    (\mode ->
                        List.filterMap
                            (\( q, state ) ->
                                if hammers state == passing mode (plain (modBy 720 (15 * q))) then
                                    Nothing

                                else
                                    Just q
                            )
                            (quarterStates mode)
                    )
                    modes
                    |> Expect.equal []
        , test "1056 blows in a day of grande sonnerie" <|
            \_ ->
                List.map (\mode -> quarterStates mode |> List.map (Tuple.second >> hammers >> List.length) |> List.sum) modes
                    |> Expect.equal [ 1056, 156 + 24 * 18, 0 ]
        , test "the drum turns once for 120 blows and the governor 567 times for a strike arbor turn" <|
            \_ ->
                let
                    w =
                        Train.wheelTurns 120
                in
                Expect.all
                    [ \_ -> abs w.drum |> Expect.within (Expect.Absolute 1.0e-9) (2 * pi)
                    , \_ -> abs (w.governor / w.arbor) |> Expect.within (Expect.Absolute 1.0e-9) 567
                    , \_ -> Plan.liftsPerBarrelTurn |> Expect.equal 120
                    ]
                    ()
        , test "a finished strike has taken its blows from the barrels, and no more" <|
            \_ ->
                let
                    before =
                        after Sonnerie Grande (3 * 3600) 30

                    ended =
                        Strike.run (before.seconds - 0.1) before
                in
                Expect.all
                    [ \_ -> ended.striking |> Expect.equal Nothing
                    , \_ -> ended.reserve.strike |> Expect.within (Expect.Absolute 1.0e-9) (0.75 - 3 / 1320)
                    ]
                    ()
        , test "the sonnerie starts as the clock runs over a quarter, except in silence or isolated" <|
            \_ ->
                let
                    over mode isolated =
                        let
                            state =
                                State.initial (day + 900.02)
                        in
                        Strike.run (day + 899.9) { state | mode = mode, isolated = isolated }
                            |> .striking
                            |> Maybe.map .kind
                in
                ( [ over Grande False, over Silent False, over Grande True ]
                , (Strike.run (day + 450) (State.initial (day + 451))).striking
                )
                    |> Expect.equal ( [ Just Sonnerie, Nothing, Nothing ], Nothing )
        , test "the pusher repeats in any mode, unless something is striking" <|
            \_ ->
                let
                    state =
                        State.initial (day + 100)

                    on =
                        Strike.repeat { state | mode = Silent }
                in
                ( Maybe.map .kind on.striking, Strike.repeat { on | mode = Grande } == { on | mode = Grande } )
                    |> Expect.equal ( Just Repeater, True )
        , test "each feeler's tip stands on its snail, and nowhere in it" <|
            \_ ->
                List.concatMap
                    (\m ->
                        touching (toFloat (60 * m) + 30) 0
                            |> List.filter (\g -> abs g > 0.003)
                            |> List.map (Tuple.pair m)
                    )
                    minutes
                    |> List.take 8
                    |> Expect.equal []
        , test "the surprise piece cannot flick while a strike holds the feeler on it" <|
            \_ ->
                let
                    surprise state =
                        Strike.pose state |> List.filter (Tuple.first >> (==) "strike-surprise") |> List.map Tuple.second

                    -- Released a tenth of a second before midnight.
                    held =
                        after Repeater Grande -0.1 0.1

                    turned a =
                        [ Pose.turn ( 0, 0 ) a ]
                in
                ( surprise held == turned (Snails.snailAngle day + Snails.retard (day - 0.1))
                , surprise held == turned (Snails.surpriseAt day)
                )
                    |> Expect.equal ( True, False )
        , test "the flag is red exactly when the reserve blocks the strike" <|
            \_ ->
                let
                    at reserve =
                        let
                            state =
                                State.initial day

                            low =
                                { state | reserve = { going = 1, strike = reserve } }

                            red =
                                Strike.pose { low | isolated = True }

                            flag =
                                List.filter (Tuple.first >> (==) "strike-isolator-red")
                        in
                        ( (Strike.repeat low).striking == Nothing, flag (Strike.pose low) == flag red )
                in
                Expect.equal (List.map at [ 0, 0.049, 0.07, 0.75 ]) [ ( True, True ), ( True, True ), ( False, False ), ( False, False ) ]
        , test "a strike takes the blows it has struck from the reserve, read where it was let off" <|
            \_ ->
                let
                    -- 12:59 repeated, put away long after the hands have moved on.
                    done =
                        after Repeater Grande (12 * 3600 + 59 * 60 + 50) 30

                    cut =
                        after Repeater Grande (12 * 3600 + 59 * 60 + 50) 2

                    used state =
                        round ((0.75 - (Strike.halt state).reserve.strike) * 1320)
                in
                Expect.equal ( used (Strike.run done.seconds done), used cut ) ( 35, List.length (List.filter (\b -> b.at <= 2) (Strike.blows cut)) )
        , test "only the blows of the frame are heard, once each, and none after a jump" <|
            \_ ->
                let
                    start =
                        Strike.repeat (State.initial (day + 12 * 3600 + 59 * 60))

                    frames n state =
                        if n == 0 then
                            []

                        else
                            let
                                next =
                                    State.advance { real = 0.1, watch = 0.1 } state

                                run =
                                    Strike.run state.seconds next
                            in
                            List.map .hammer (Strike.heard state next) ++ frames (n - 1) run

                    jumped =
                        State.initial (day + 900.5)
                in
                Expect.equal ( List.length (frames 300 start), Strike.heard (State.initial day) jumped ) ( 35, [] )
        , test "the slide travels to its detent, and silence stops a sonnerie" <|
            \_ ->
                let
                    state =
                        State.initial (day + 900.02)

                    struck =
                        Strike.run (day + 899.9) { state | mode = Grande }

                    silenced =
                        Strike.setMode Silent (State.advance { real = 2, watch = 2 } struck)

                    half =
                        State.advance { real = 0.175, watch = 0 } silenced
                in
                ( ( silenced.striking, silenced.slide, half.slide )
                , (State.advance { real = 1, watch = 0 } half).slide
                )
                    |> Expect.equal ( ( Nothing, Just 0, Just -0.5 ), Nothing )
        , test "the differential's second output turns only for the date repeater, and shares the barrels" <|
            \_ ->
                let
                    moment =
                        Moment.at (State.initial day)

                    turn id m =
                        Train.pose m
                            |> List.filter (Tuple.first >> (==) id)
                            |> List.map Tuple.second

                    dated =
                        { moment | dateLifts = 20 }

                    about a =
                        [ Pose.turn ( Layout.strikeBarrel.x, Layout.strikeBarrel.y ) a ]
                in
                Expect.equal
                    [ turn "strike-sun-2" moment == about 0
                    , turn "strike-sun-2" dated == about (-pi / 3)
                    , turn "strike-drum" dated == turn "strike-drum" moment
                    , turn "strike-barrel" dated /= turn "strike-barrel" moment
                    , turn "strike-date-detent" dated /= turn "strike-date-detent" moment
                    ]
                    [ True, True, True, True, True ]
        , test "button 86 withdraws the hour stop around the full hour only, and pin 82 for the repeater" <|
            \_ ->
                let
                    stop slide seconds press =
                        Stop.angle { slide = slide, seconds = seconds, press = press, fallen = 0 }

                    petite =
                        1
                in
                Expect.equal
                    [ Stop.free { slide = petite, seconds = 3600, press = 0 }
                    , Stop.free { slide = petite, seconds = 4500, press = 0 }
                    , Stop.free { slide = petite, seconds = 5400, press = 0 }
                    , Stop.free { slide = petite, seconds = 6300, press = 0 }
                    , Stop.free { slide = petite, seconds = 4500, press = 1 }
                    , Stop.free { slide = 0, seconds = 4500, press = 0 }
                    , abs (stop petite 4500 0) > 0.15
                    ]
                    [ True, False, False, False, True, True, True ]
        , test "the hours are sounded only with the stop withdrawn" <|
            \_ ->
                let
                    reading =
                        { hour = 10, quarter = 1, minute = 0 }
                in
                Expect.equal
                    [ Plan.counts Sonnerie Petite False reading
                    , Plan.counts Sonnerie Grande True reading
                    , Plan.counts Repeater Petite True reading
                    ]
                    [ Plan.Counts 0 1 0, Plan.Counts 10 1 0, Plan.Counts 10 1 0 ]
        , test "planted: a feeler stopped short does not touch" <|
            \_ -> touching (7 * 3600 + 40 * 60) 0.02 |> List.all (\g -> abs g > 0.003) |> Expect.equal True
        , test "the teeth lift and drop each hammer once for each of its blows, just before it sounds" <|
            \_ ->
                let
                    state =
                        after Repeater Grande (12 * 3600 + 59 * 60 + 20) 0

                    fallen =
                        drops state 28.7

                    sounded =
                        Plan.blowTimes (Plan.sequence (Plan.Counts 12 3 14))

                    late =
                        List.filter
                            (\b -> not (List.any (\( h, t ) -> h == b.hammer && t > b.at - 0.15 && t <= b.at + 0.011) fallen))
                            sounded
                in
                Expect.equal ( ( count Low fallen, count Middle fallen, count High fallen ), late ) ( ( 15, 3, 17 ), [] )
        ]
