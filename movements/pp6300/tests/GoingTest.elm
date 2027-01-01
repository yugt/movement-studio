module GoingTest exposing (suite)

{-| The going side against plain arithmetic: rates, the order and the contact of
the escapement over a full oscillation, both second-zone displays for every
zone, the pushers, and the reserve. Each check that could pass by looking at
nothing has a planted fault.
-}

import Display exposing (Hand(..))
import Expect
import Going
import Going.Balance as Balance
import Going.Barrels as Barrels
import Going.Escapement as Escapement
import Going.Follow as Follow
import Going.Gear as Gear
import Going.Motion as Motion
import Kit exposing (Point)
import Layout
import Pose exposing (Pose)
import State exposing (State)
import Test exposing (Test, describe, test)
import Watch.Lever exposing (Phase(..))


near : Float -> Float -> Float -> Bool
near slack a b =
    abs (a - b) <= slack


{-| The difference of two angles, in (-pi, pi].
-}
apart : Float -> Float -> Float
apart a b =
    atan2 (sin (a - b)) (cos (a - b))


posed : State -> String -> Pose
posed state id =
    Going.pose state
        |> List.filter (\( i, _ ) -> i == id)
        |> List.head
        |> Maybe.map Tuple.second
        |> Maybe.withDefault Pose.still


turnOf : State -> String -> Float
turnOf state id =
    let
        p =
            posed state id
    in
    2 * atan2 p.qz p.qw



-- Rates


{-| Turns clockwise per hour, measured over `seconds` from the pose.
-}
clockwise : String -> Float -> Float
clockwise id seconds =
    -(apart (turnOf (State.initial seconds) id) (turnOf (State.initial 0) id)) / (2 * pi) * 3600 / seconds


rates : Test
rates =
    describe "rates"
        [ test "hands, train and barrel turn as their teeth say" <|
            \_ ->
                Expect.all
                    (List.map
                        (\( id, perHour, over ) _ -> clockwise id over |> Expect.within (Expect.Relative 1.0e-6) perHour)
                        [ ( "centre-arbor", 1, 600 )
                        , ( "centre-wheel", 1, 600 )
                        , ( "cannon-pinion", 1, 600 )
                        , ( "hour-wheel", 1 / 12, 3600 )
                        , ( "zone-tube", 1 / 12, 3600 )
                        , ( "day-night-disc", -1 / 24, 3600 )
                        , ( "third-wheel", -8, 60 )
                        , ( "fourth-wheel", 60, 10 )
                        , ( "escape-wheel", -630, 1 )
                        , ( "going-barrel", 1 / 8, 3600 )
                        ]
                    )
                    ()
        , test "setting the hands turns the centre arbor and not the train" <|
            \_ ->
                let
                    s =
                        State.initial 100

                    set =
                        { s | setting = 900, seconds = 1000 }
                in
                Expect.all
                    [ \_ -> apart (turnOf set "centre-wheel") (turnOf s "centre-wheel") |> Expect.within (Expect.Absolute 1.0e-9) 0
                    , \_ -> apart (turnOf set "centre-arbor") (turnOf s "centre-arbor") |> Expect.within (Expect.Absolute 1.0e-9) (-pi / 2)
                    ]
                    ()
        , test "the moved third arbor keeps whole meshes and clears the centre arbor" <|
            \_ ->
                let
                    centres ( a, b ) =
                        near 2.0e-3 (sqrt ((a.arbor.x - b.arbor.x) ^ 2 + (a.arbor.y - b.arbor.y) ^ 2)) (a.mod * toFloat (a.teeth + b.teeth) / 2)
                            && near 1.0e-9 a.mod b.mod

                    gap =
                        sqrt (Gear.third.x ^ 2 + Gear.third.y ^ 2) - Layout.tipRadius Gear.thirdWheel - 0.25
                in
                Expect.equal ( List.filter (not << centres) Gear.meshes |> List.map (Tuple.first >> .id), gap > 0.05 ) ( [], True )
        ]



-- Escapement


escapeAt : Point
escapeAt =
    ( Layout.escape.x, Layout.escape.y )


{-| One oscillation, two beats, in `n` steps.
-}
oscillation : Int -> List State
oscillation n =
    List.map (\i -> State.initial (3600 + 2 / 7 * toFloat i / toFloat n)) (List.range 0 (n - 1))


{-| The least distance between the teeth and the two stones; negative when one
has entered the other. `slip` turns the wheel against its place.
-}
stoneGap : Float -> State -> Float
stoneGap slip state =
    let
        sample =
            Escapement.sample state

        wheel =
            List.map (about (Escapement.escapeTurn sample.release + slip)) Escapement.escapeOutline

        about angle ( x, y ) =
            Kit.add escapeAt (Kit.rotate angle ( x - Tuple.first escapeAt, y - Tuple.second escapeAt ))

        stones =
            List.map
                (\side -> List.map (Kit.rotate sample.fork >> Escapement.world) (Escapement.stoneOutline side))
                [ -1, 1 ]

        between stone =
            List.map (\v -> Follow.clearance stone v 0) (List.filter (close stone) wheel)
                ++ List.map (\v -> Follow.clearance wheel v 0) stone

        close stone ( x, y ) =
            List.any (\( a, b ) -> (a - x) ^ 2 + (b - y) ^ 2 < 0.25) stone
    in
    List.concatMap between stones
        |> List.minimum
        |> Maybe.withDefault 99


{-| How far the roller pin is from the fork; negative inside it.
-}
pinGap : Float -> State -> Float
pinGap shift state =
    let
        sample =
            Escapement.sample state

        line =
            atan2 (Layout.pallet.y - Layout.balance.y) (Layout.pallet.x - Layout.balance.x)

        pin =
            Kit.polar ( Layout.balance.x, Layout.balance.y ) Escapement.rollerRadius (line + sample.balance + shift)

        fork =
            List.map (Kit.rotate sample.fork >> Escapement.world) Escapement.forkOutline
    in
    Follow.clearance fork pin Escapement.pin


phasesOf : List State -> List Phase
phasesOf =
    List.map (Escapement.sample >> .phase)
        >> List.foldl
            (\p seen ->
                if List.head seen == Just p then
                    seen

                else
                    p :: seen
            )
            []
        >> List.reverse


escapement : Test
escapement =
    describe "escapement"
        [ test "each beat goes free, unlock, impulse, drop, lock" <|
            \_ ->
                phasesOf (oscillation 2000)
                    |> Expect.equal [ Free, Unlock, Impulse, Drop, Locked, Free, Unlock, Impulse, Drop, Locked ]
        , test "the wheel goes half a tooth a beat, back only by the draw" <|
            \_ ->
                let
                    turned =
                        List.map (Escapement.sample >> .release) (oscillation 2000)

                    steps =
                        List.map2 (\a b -> b - a) turned (List.drop 1 turned)
                in
                Expect.all
                    [ \_ -> (Escapement.released (State.initial (3600 + 2 / 7)) - Escapement.released (State.initial 3600)) |> Expect.within (Expect.Absolute 1.0e-6) 2
                    , \_ -> List.minimum steps |> Maybe.withDefault -1 |> Expect.greaterThan -0.02
                    , \_ -> List.sum (List.filter (\s -> s < 0) steps) |> Expect.greaterThan -0.07
                    ]
                    ()
        , test "a tooth is on a stone but for the drop, and never in one" <|
            \_ ->
                let
                    gaps =
                        List.map (\s -> ( (Escapement.sample s).phase, stoneGap 0 s )) (oscillation 600)
                in
                Expect.all
                    [ \_ -> List.filter (\( _, g ) -> g < -1.0e-3) gaps |> Expect.equal []
                    , \_ -> List.filter (\( p, g ) -> p /= Drop && g > 3.0e-3) gaps |> Expect.equal []
                    , \_ -> List.filter (\( p, g ) -> p == Drop && g > 0.01) gaps |> Expect.notEqual []
                    ]
                    ()
        , test "planted: a wheel one degree out is found in a stone" <|
            \_ -> List.map (stoneGap (degrees 1)) (oscillation 200) |> List.minimum |> Maybe.withDefault 0 |> Expect.lessThan -5.0e-3
        , test "the roller pin never enters the fork over a full swing" <|
            \_ -> List.map (pinGap 0) (oscillation 1500) |> List.minimum |> Maybe.withDefault -1 |> Expect.greaterThan -1.0e-3
        , test "planted: a pin set out of line is found in the fork" <|
            \_ -> List.map (pinGap (degrees 8)) (oscillation 600) |> List.minimum |> Maybe.withDefault 0 |> Expect.lessThan -0.02
        , test "the spring's collet end turns with the balance and its stud end stands" <|
            \_ ->
                let
                    s =
                        State.initial 3600.1

                    swing =
                        (Escapement.sample s).balance
                in
                Expect.all
                    [ \_ -> turnOf s "hairspring-01" |> apart swing |> Expect.within (Expect.Absolute 1.0e-9) 0
                    , \_ -> turnOf s ("hairspring-" ++ String.fromInt (List.length Balance.coils)) |> Expect.within (Expect.Absolute 1.0e-9) 0
                    ]
                    ()
        ]



-- Second zone


{-| The zone hand in hours from 12, from the tube's turn.
-}
zoneShows : State -> Float
zoneShows state =
    let
        h =
            -(turnOf state "zone-tube") / (2 * pi) * 12
    in
    h - 12 * toFloat (floor (h / 12 + 1.0e-6))


{-| Whether the window sees white, from the disc's turn: white is the half of
the disc that stands at the window at noon.
-}
dayShows : Float -> State -> Bool
dayShows slip state =
    let
        line =
            atan2 (Layout.windows.dayNight.y - Layout.dayNight.y) (Layout.windows.dayNight.x - Layout.dayNight.x)

        seen =
            line - turnOf state "day-night-disc" - slip
    in
    cos (seen - (line - pi)) > 0


everyZone : List ( Int, Float )
everyZone =
    List.concatMap (\z -> List.map (\h -> ( z, toFloat h * 3600 + 1234 )) (List.range 0 23)) (List.range 0 23)


zoneState : ( Int, Float ) -> State
zoneState ( zone, seconds ) =
    let
        s =
            State.initial seconds
    in
    { s | zoneHours = zone }


zoneHour : ( Int, Float ) -> Float
zoneHour ( zone, seconds ) =
    let
        h =
            seconds / 3600 + toFloat zone
    in
    h - 24 * toFloat (floor (h / 24))


secondZone : Test
secondZone =
    describe "second zone"
        [ test "the hand shows the zone's hour of twelve, for every zone and hour" <|
            \_ ->
                everyZone
                    |> List.filter
                        (\c ->
                            let
                                want =
                                    zoneHour c

                                got =
                                    zoneShows (zoneState c)
                            in
                            abs (apart (got / 12 * 2 * pi) (want / 12 * 2 * pi)) > 1.0e-3
                        )
                    |> Expect.equal []
        , test "the window is white from 6 to 18 of the zone, blue otherwise" <|
            \_ ->
                everyZone
                    |> List.filter (\c -> dayShows 0 (zoneState c) /= (zoneHour c >= 6 && zoneHour c < 18))
                    |> Expect.equal []
        , test "planted: a disc three teeth out shows the wrong half" <|
            \_ ->
                everyZone
                    |> List.filter (\c -> dayShows (3 * 2 * pi / 64) (zoneState c) /= (zoneHour c >= 6 && zoneHour c < 18))
                    |> Expect.notEqual []
        , test "a press ends one step on, from any place of the star" <|
            \_ ->
                List.concatMap
                    (\i ->
                        List.map (\ahead -> Motion.step ahead (toFloat i * degrees 1.3) 1) [ True, False ]
                    )
                    (List.range 0 60)
                    |> List.filter (\a -> not (near 1.0e-9 a (degrees 30)))
                    |> Expect.equal []
        , test "the finger carries the star past half a step before the jumper takes it" <|
            \_ ->
                List.concatMap
                    (\i ->
                        List.map (\ahead -> Motion.step ahead (toFloat i * degrees 1.3) 0.55) [ True, False ]
                    )
                    (List.range 0 60)
                    |> List.filter (\a -> a < degrees 15 || a > degrees 46)
                    |> Expect.equal []
        , test "a press is seen from its start to its end without a jump" <|
            \_ ->
                let
                    s =
                        State.initial 5000

                    pressed i =
                        zoneShows { s | zoneHours = 1, push = Just { ahead = True, elapsed = State.pushSeconds * toFloat i / 100 } }

                    shows =
                        List.map pressed (List.range 0 100)

                    jumps =
                        List.map2 (\a b -> abs (apart (a * pi / 6) (b * pi / 6))) shows (List.drop 1 shows)
                in
                Expect.all
                    [ \_ -> pressed 0 |> Expect.within (Expect.Absolute 1.0e-6) (zoneShows s)
                    , \_ -> pressed 100 |> Expect.within (Expect.Absolute 1.0e-6) (zoneShows { s | zoneHours = 1 })
                    , \_ -> List.maximum jumps |> Maybe.withDefault 9 |> Expect.lessThan (degrees 6)
                    ]
                    ()
        ]



-- Dial hands


dialHands : Test
dialHands =
    test "the hour, minute and second zone hands read what their arbors stand at, set and mid-push" <|
        \_ ->
            let
                s =
                    State.initial 36000

                state =
                    { s | setting = 4500, zoneHours = 5, push = Just { ahead = True, elapsed = State.pushSeconds * 0.4 } }

                off hand id =
                    apart (turnOf state id) (-(Display.angle hand (Display.fromState state)) * pi / 180)
                        |> abs
            in
            Expect.all
                [ \_ -> off Hour "hour-wheel" |> Expect.lessThan 1.0e-6
                , \_ -> off Minute "cannon-pinion" |> Expect.lessThan 1.0e-6
                , \_ -> off SecondZone "zone-tube" |> Expect.lessThan 1.0e-6

                -- Planted: a zone one hour out must not pass.
                , \_ ->
                    apart (turnOf state "zone-tube") (-(Display.angle SecondZone (Display.fromState { state | zoneHours = 6, push = Nothing })) * pi / 180)
                        |> abs
                        |> Expect.greaterThan 0.1
                ]
                ()



-- Reserve


reserve : Test
reserve =
    describe "reserve"
        [ test "each mainspring shows one state, and they change with the reserve" <|
            \_ ->
                let
                    shown r =
                        let
                            s =
                                State.initial 0

                            gone =
                                Going.hidden { s | reserve = { going = r, strike = 0 } }
                        in
                        List.filter (\id -> not (List.member id gone)) Barrels.springIds
                in
                Expect.equal (List.map shown [ 0, 0.5, 1 ])
                    [ [ "mainspring-upper-unwound", "mainspring-lower-unwound" ]
                    , [ "mainspring-upper-half-wound", "mainspring-lower-half-wound" ]
                    , [ "mainspring-upper-wound", "mainspring-lower-wound" ]
                    ]
        , test "winding turns the arbor nine times, and the click stays on the ratchet" <|
            \_ ->
                let
                    s =
                        State.initial 0

                    at r =
                        { s | reserve = { going = r, strike = 0 } }

                    swings =
                        List.map (\i -> turnOf (at (toFloat i / 1000)) "going-click") (List.range 0 100)
                in
                Expect.all
                    [ \_ -> turnOf (at (1 / 72)) "going-barrel-arbor" |> Expect.within (Expect.Absolute 1.0e-9) (-pi / 4)
                    , \_ -> (Maybe.withDefault 0 (List.maximum swings) - Maybe.withDefault 0 (List.minimum swings)) |> Expect.greaterThan 0.02
                    ]
                    ()
        ]


suite : Test
suite =
    describe "Going" [ rates, escapement, secondZone, dialHands, reserve ]
