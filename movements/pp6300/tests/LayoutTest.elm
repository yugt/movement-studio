module LayoutTest exposing (suite)

{-| The arithmetic of the layout: whole teeth come from the types; here are
matching modules, exact centres, clearances between discs and staffs by height,
the plate and gongs, exact rates, reserves and the height stack. Wheels are
treated as discs; tooth form and everything that is not a wheel is for the
solid checks. Each planted fault must be reported.
-}

import Expect
import Layout exposing (Envelope, Layer, Rate, Span, Wheel)
import State
import Test exposing (Test, describe, test)


type alias Disc =
    { id : String, arbor : Layout.Arbor, tip : Float, z : Span }


type alias Study =
    { wheels : List Wheel
    , envelopes : List Envelope
    , meshes : List ( Wheel, Wheel )
    , layers : List Layer
    , liftingBarrelTurns : Int
    }


study : Study
study =
    { wheels = Layout.wheels
    , envelopes = Layout.envelopes
    , meshes = Layout.meshes
    , layers = Layout.layers
    , liftingBarrelTurns = Layout.strike.barrelTurnsUsed
    }


discs : Study -> List Disc
discs s =
    List.map (\w -> Disc w.id w.arbor (Layout.tipRadius w) w.z) s.wheels
        ++ List.map (\e -> Disc e.id e.arbor e.radius e.z) s.envelopes


overlap : Span -> Span -> Bool
overlap a b =
    a.low < b.high - 1.0e-9 && b.low < a.high - 1.0e-9


distance : Layout.Arbor -> Layout.Arbor -> Float
distance a b =
    sqrt ((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)


meshed : Study -> String -> String -> Bool
meshed s a b =
    let
        pairs =
            List.map (\( u, v ) -> ( u.id, v.id )) s.meshes ++ Layout.contacts
    in
    List.member ( a, b ) pairs || List.member ( b, a ) pairs


problems : Study -> List String
problems s =
    let
        all =
            discs s

        inside d =
            let
                reach =
                    sqrt (d.arbor.x ^ 2 + d.arbor.y ^ 2) + d.tip

                wheelsLayer =
                    Layout.deep 3.4 6.6
            in
            if d.z.low < 0 || d.z.high > Layout.height then
                Just (d.id ++ ": outside the height")

            else if reach > Layout.plateRadius then
                Just (d.id ++ ": outside the plate")

            else if d.z.low >= wheelsLayer.low - 1.0e-9 && d.z.high <= wheelsLayer.high + 1.0e-9 && reach > Layout.gongInnerRadius then
                Just (d.id ++ ": reaches the gongs")

            else
                Nothing

        mesh ( u, v ) =
            if abs (u.mod - v.mod) > 1.0e-6 then
                Just (u.id ++ " / " ++ v.id ++ ": modules differ")

            else if abs (u.mod * toFloat (u.teeth + v.teeth) / 2 - distance u.arbor v.arbor) > 2.0e-3 then
                Just (u.id ++ " / " ++ v.id ++ ": wrong centres")

            else if not (overlap u.z v.z) then
                Just (u.id ++ " / " ++ v.id ++ ": not in one plane")

            else
                Nothing

        pairs list =
            case list of
                first :: rest ->
                    List.map (Tuple.pair first) rest ++ pairs rest

                [] ->
                    []

        collide ( u, v ) =
            if u.arbor.id == v.arbor.id || meshed s u.id v.id || not (overlap u.z v.z) || distance u.arbor v.arbor - u.tip - v.tip >= 0 then
                Nothing

            else
                Just (u.id ++ " collides with " ++ v.id)

        -- A staff runs from pivot to pivot, over everything its arbor carries.
        staffs w =
            let
                own =
                    List.filter (\o -> o.arbor.id == w.arbor.id) all

                reach =
                    Span (List.foldl (.z >> .low >> min) 99 own - 0.15) (List.foldl (.z >> .high >> max) -99 own + 0.15)
            in
            List.filterMap
                (\d ->
                    if
                        (d.arbor.id == w.arbor.id)
                            || not (overlap d.z reach)
                            || List.any (\o -> meshed s o.id d.id && overlap o.z d.z) own
                            || (distance w.arbor d.arbor - d.tip - w.arbor.staff >= 0.05)
                    then
                        Nothing

                    else
                        Just (d.id ++ " meets the " ++ w.arbor.id ++ " staff")
                )
                all

        gaps =
            List.map2
                (\above below ->
                    if abs (above.z.low - below.z.high) > 1.0e-9 then
                        Just ("gap above " ++ below.id)

                    else
                        Nothing
                )
                s.layers
                (List.drop 1 s.layers)
                |> List.filterMap identity

        stack =
            case ( List.head s.layers, List.head (List.reverse s.layers) ) of
                ( Just top, Just bottom ) ->
                    if abs (top.z.high - Layout.height) < 1.0e-9 && abs bottom.z.low < 1.0e-9 then
                        []

                    else
                        [ "layers height" ]

                _ ->
                    [ "no layers" ]

        blows =
            toFloat (s.liftingBarrelTurns * Layout.strike.liftsPerLifterTurn * Layout.goingDrum.teeth) / 8

        reserve =
            if blows < toFloat (Layout.strike.blowsPerDay * Layout.strike.reserveHours) / 24 then
                [ "strike barrel gives too few blows" ]

            else
                []
    in
    List.filterMap inside all
        ++ List.filterMap mesh s.meshes
        ++ List.filterMap collide (pairs all)
        ++ List.concatMap staffs all
        ++ gaps
        ++ stack
        ++ reserve


change : String -> (Wheel -> Wheel) -> Study
change id f =
    let
        one w =
            if w.id == id then
                f w

            else
                w
    in
    { study | wheels = List.map one study.wheels, meshes = List.map (\( a, b ) -> ( one a, one b )) study.meshes }


reports : String -> Study -> Test
reports name faulty =
    test name <| \_ -> problems faulty |> Expect.notEqual []


suite : Test
suite =
    describe "Layout"
        [ test "wheels, centres, clearances, layers and reserves agree" <|
            \_ -> problems study |> Expect.equal []
        , reports "one tooth more" (change "third-wheel" (\w -> { w | teeth = w.teeth + 1 }))
        , reports "arbor moved" (change "fourth-pinion" (\w -> { w | arbor = Layout.third }))
        , reports "wheel raised into another" (change "lifter-wheel" (\w -> { w | z = Layout.deep 2.6 2.9 }))
        , reports "springs too wide" { study | envelopes = List.map (\e -> { e | radius = e.radius + 2 }) study.envelopes }
        , reports "small strike barrel" { study | liftingBarrelTurns = 5 }
        , reports "height" { study | layers = List.map (\l -> { l | z = Span l.z.low (l.z.high + 0.3) }) study.layers }
        , test "the train beats 25,200 times an hour, 72 hours from nine barrel turns" <|
            \_ ->
                let
                    r =
                        Layout.rate
                in
                Expect.equal
                    ( [ r.barrel, r.centre, r.third, r.fourth, r.escape ]
                    , ( r.escape.turns * Layout.going.escapeTeeth * 2, Layout.going.barrelTurnsUsed * Layout.going.barrelHoursPerTurn )
                    )
                    ( [ Rate -1 8, Rate -1 1, Rate 8 1, Rate -60 1, Rate 630 1 ]
                    , ( Layout.going.vibrationsPerHour, Layout.going.reserveHours )
                    )
        , test "the motion work is 12 to 1 and turns the hands clockwise" <|
            \_ -> Expect.equal ( Layout.rate.centre, Layout.rate.hour ) ( Rate -1 1, Rate -1 12 )
        , test "a wheel's angle follows the beats of the day" <|
            \_ ->
                let
                    turns r seconds =
                        Layout.turned r (State.initial seconds) / (2 * pi)
                in
                -- 10:08:00; half a second later the escape wheel has moved three beats.
                Expect.all
                    [ \_ -> turns Layout.rate.hour (86400 * 20000 + 36480) |> Expect.within (Expect.Absolute 1.0e-9) (1 - 10.133333333333333 / 12)
                    , \_ -> turns Layout.rate.centre 36480 |> Expect.within (Expect.Absolute 1.0e-9) (1 - 8 / 60)
                    , \_ -> turns Layout.rate.escape 0.5 |> Expect.within (Expect.Absolute 1.0e-9) (3 * 630 / 25200)
                    ]
                    ()
        , test "heights map to exploded levels" <|
            \_ ->
                List.map (\z -> List.length (List.filter (\e -> e <= z) Layout.levelEdges) - 3) [ -2, -0.8, -0.15, 0.4, 5, 7.7, 10, 10.85, 11.5, 13 ]
                    |> Expect.equal [ -3, -2, -2, -1, 1, 2, 3, 4, 4, 5 ]
        ]
