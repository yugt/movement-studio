module ChronoTest exposing (suite)

import Base.Chrono
import Base.Chrono.Controls as Controls
import Base.Chrono.Logic as Logic exposing (Main(..))
import Base.Chrono.Plan as Plan
import Base.Chrono.Split as Split
import Dict
import Drive
import Expect
import Layout
import Model exposing (Pose, State)
import Show
import Test exposing (Test, describe, test)


rest : State
rest =
    Model.rest


{-| Chronograph times a whole number of teeth from `running`, so that the clutch closes tooth in gap.
-}
states : List ( String, State )
states =
    [ ( "reset", rest )
    , ( "running", { rest | running = 17.3, chrono = 23.3, chronoOn = True } )
    , ( "stopped", { rest | running = 41, chrono = 95.4 } )
    , ( "running, split held", { rest | running = 50.2, chrono = 47.2, chronoOn = True, split = Just 12.4 } )
    , ( "stopped, split held", { rest | chrono = 201, split = Just 188 } )
    ]


posed : State -> String -> Pose
posed s id =
    Dict.fromList (Base.Chrono.pose s) |> Dict.get id |> Maybe.withDefault Model.still


apply : Pose -> ( Float, Float ) -> ( Float, Float )
apply p ( x, y ) =
    ( p.x + x * cos p.angle - y * sin p.angle, p.y + x * sin p.angle + y * cos p.angle )


{-| Which beaks have dropped between columns, and any that stand inside a column instead.
-}
columns : State -> Float -> ( List String, List String )
columns s wheelFault =
    let
        look b =
            let
                wheel =
                    if b.column == Plan.chronoColumn then
                        "chrono-column-wheel"

                    else
                        "chrono-split-column-wheel"

                ( x, y ) =
                    apply (posed s b.part) b.at

                ( cx, cy ) =
                    b.column

                distance =
                    Plan.distance b.column ( x, y )

                period =
                    2 * pi / toFloat b.columns

                off =
                    atan2 (y - cy) (x - cx) - (posed s wheel).angle - wheelFault

                fromGap =
                    off - period * toFloat (round (off / period))

                room =
                    degrees b.gap / 2 - asin (Plan.beak.radius / distance) + 0.01

                dropped =
                    distance < 1.75

                clash =
                    distance < Plan.beak.out - 0.03 && abs fromGap > room
            in
            ( b.part, dropped, clash )

        seen =
            List.map look (Controls.beaks ++ Split.beaks)
    in
    ( seen |> List.filter (\( _, d, _ ) -> d) |> List.map (\( p, _, _ ) -> p) |> List.sort
    , seen |> List.filter (\( _, _, c ) -> c) |> List.map (\( p, _, _ ) -> p)
    )


expected : State -> List String
expected s =
    List.sort
        ((case Logic.main_ s of
            Reset ->
                [ "chrono-hammer-lever" ]

            Running ->
                [ "chrono-clutch-lever" ]

            Stopped ->
                [ "chrono-brake" ]
         )
            ++ (if Logic.splitHeld s then
                    [ "chrono-clamp-lower", "chrono-clamp-upper", "chrono-isolator-lever" ]

                else
                    []
               )
        )


{-| How far each hammer face stands off its heart (negative: inside it), sampled along the face.
-}
hammerGaps : State -> List Float
hammerGaps s =
    let
        gap f =
            let
                notch =
                    degrees f.towards + (posed s (heartOf f.part)).angle

                d =
                    Plan.heartRest 0 + 0.005

                sample i =
                    let
                        ( x, y ) =
                            apply (posed s f.part)
                                (Plan.polar (Plan.polar f.axis d f.towards) (toFloat i * 0.07) (f.towards + 90))

                        ( ax, ay ) =
                            f.axis
                    in
                    Plan.distance f.axis ( x, y ) - Plan.heartAt (atan2 (y - ay) (x - ax) - notch)
            in
            List.range -10 10 |> List.map sample |> List.minimum |> Maybe.withDefault -1

        heartOf part =
            if part == "chrono-hammer" then
                "chrono-reset-heart"

            else
                "chrono-counter-heart"
    in
    List.map gap Controls.faces


rollerGap : State -> Float
rollerGap s =
    let
        ( x, y ) =
            apply (posed s "chrono-split-lever") (Split.rollerAt False)

        notch =
            degrees 200 + (posed s "chrono-split-heart").angle

        nearest =
            List.range 0 720
                |> List.map
                    (\i ->
                        let
                            a =
                                toFloat i * pi / 360
                        in
                        Plan.distance ( x, y ) (Plan.polar Plan.centre (Plan.heartAt (a - notch)) (a * 180 / pi))
                    )
                |> List.minimum
                |> Maybe.withDefault 0
    in
    if sqrt (x * x + y * y) > Plan.heartRadius.max then
        nearest - Split.rollerRadius

    else
        min 0 (nearest - Split.rollerRadius)


times : List Float
times =
    List.map (\i -> 7.31 * toFloat i) (List.range 1 40)


suite : Test
suite =
    describe "Chronograph"
        [ test "the train turns the chronograph wheel once a minute, against the cage's sense" <|
            \_ ->
                let
                    s =
                        { rest | running = 60, chrono = 60, chronoOn = True }

                    teeth id =
                        Base.Chrono.wheels |> List.filter (\w -> w.id == id) |> List.map (.teeth >> toFloat) |> List.sum

                    first =
                        (posed s "chrono-coupling-1").angle
                in
                Expect.all
                    [ -- the cage turns by -2 pi a minute
                      \_ -> first |> Expect.within (Expect.Absolute 1.0e-9) (2 * pi * 100 / teeth "chrono-coupling-1")
                    , \_ ->
                        (first * teeth "chrono-coupling-2" / teeth "chrono-wheel")
                            |> Expect.within (Expect.Absolute 1.0e-9) (posed s "chrono-wheel").angle
                    , \_ -> (posed s "chrono-arbor").angle |> Expect.within (Expect.Absolute 1.0e-9) (Show.back (Show.chrono s))
                    , \_ -> (posed s "chrono-split-wheel").angle |> Expect.within (Expect.Absolute 1.0e-9) (Show.back (Show.split s))
                    ]
                    ()
        , test "no lever beak meets a column while a column wheel steps" <|
            \_ ->
                let
                    started =
                        Drive.chronoPush rest

                    split =
                        Drive.chronoSplit (Drive.advance 7 1 started)

                    stopped =
                        Drive.chronoPush (Drive.advance 1 1 started)

                    pushes =
                        [ started
                        , stopped
                        , Drive.chronoPush (Drive.advance 1 1 stopped)
                        , split
                        , Drive.chronoSplit (Drive.advance 1 1 split)
                        ]

                    meets push seconds ( step, followers ) =
                        let
                            s =
                                { push | press = Maybe.map (\p -> { p | seconds = seconds }) push.press }
                        in
                        followers
                            |> List.filter
                                (\( id, f ) ->
                                    List.any
                                        (\p -> Plan.pillarDistance f (step s) (apply (posed s id) p) < Plan.beak.radius - 0.01)
                                        f.probes
                                )
                            |> List.map (\( id, _ ) -> ( id, seconds ))
                in
                pushes
                    |> List.concatMap
                        (\push ->
                            List.range 0 80
                                |> List.concatMap
                                    (\i ->
                                        List.concatMap (meets push (0.005 * toFloat i))
                                            [ ( Logic.columnStep, Controls.followers ), ( Logic.splitStep, Split.followers ) ]
                                    )
                        )
                    |> Expect.equal []
        , test "the clutch closes only when running" <|
            \_ ->
                let
                    -- tip to tip: half the teeth and the addendum of each wheel
                    tips =
                        Layout.chronoModule * (19 + 0.95 + 50 + 0.95)

                    away ( _, s ) =
                        let
                            open =
                                Plan.turned Plan.coupling.first Plan.clutchOpening Plan.coupling.second

                            there =
                                Plan.distance Plan.centre (apply (posed s "chrono-coupling-2") open)
                        in
                        if Logic.main_ s == Running then
                            abs (there - Layout.chronoModule * 69) < 0.005

                        else
                            there > tips + 0.03
                in
                Expect.equal [] (List.filter (away >> not) states |> List.map Tuple.first)
        , test "the minute counter is stepped once a minute and agrees with the display at each minute" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal [ 0, 0, 3, 6, 6 ] (List.map Logic.counterDegrees [ 0, 59, 59.5, 60, 119 ])
                    , \_ ->
                        Expect.equal []
                            (List.range 0 59
                                |> List.filter (\m -> abs (Logic.counterDegrees (60 * toFloat m) - Show.counter { rest | chrono = 60 * toFloat m }) > 1.0e-6)
                            )
                    , \_ ->
                        -- one tooth of the 36-tooth finger wheel a minute
                        (posed { rest | chrono = 60 } "chrono-counter-finger-wheel").angle
                            |> Expect.within (Expect.Absolute 1.0e-9) (-2 * pi / 36)
                    ]
                    ()
        , test "in every state the right beaks drop between columns and none stands inside one" <|
            \_ ->
                Expect.equal
                    (List.map (\( n, s ) -> ( n, ( expected s, [] ) )) states)
                    (List.map (\( n, s ) -> ( n, columns s 0 )) states)
        , test "planted fault: a column wheel one step out is caught" <|
            \_ ->
                Tuple.second (columns rest (degrees 20))
                    |> Expect.notEqual []
        , test "one push turns the chronograph column wheel a third of a column, always forward" <|
            \_ ->
                let
                    after =
                        [ { rest | chronoOn = True }, { rest | chrono = 10 }, rest ]

                    turn s =
                        let
                            early =
                                { s | press = Just { button = "start", seconds = 0, released = Nothing } }
                        in
                        (posed s "chrono-column-wheel").angle - (posed early "chrono-column-wheel").angle
                in
                Expect.equal [] (List.filter (\s -> abs (turn s - degrees 20) > 1.0e-9) after)
        , test "the hammers rest on the hearts in reset and clear them at every other time" <|
            \_ ->
                let
                    stopped t =
                        { rest | chrono = t }
                in
                Expect.all
                    [ \_ -> Expect.equal [] (hammerGaps rest |> List.filter (\g -> g < 0 || g > 0.02))
                    , \_ -> Expect.equal [] (List.concatMap (stopped >> hammerGaps) (times ++ List.map ((*) 11) times) |> List.filter (\g -> g < 0.05))
                    ]
                    ()
        , test "the split roller follows its heart when free and is held clear of it when split" <|
            \_ ->
                let
                    free t =
                        rollerGap { rest | chrono = t }

                    held t =
                        rollerGap { rest | chrono = t, split = Just 5 }
                in
                Expect.all
                    [ \_ -> Expect.equal [] (List.filter (\t -> abs (free t) > 0.01) times)
                    , \_ -> Expect.equal [] (List.filter (\t -> held t < 0.1) times)
                    ]
                    ()
        , test "brake and clamp pads touch their wheels only when applied" <|
            \_ ->
                let
                    wrong ( name, s ) =
                        let
                            brake =
                                Plan.distance Plan.centre (apply (posed s "chrono-brake") Controls.brakePad)

                            -- chronograph wheel tips and pad radius
                            braked =
                                brake - (Layout.chronoModule * 50.95 + 0.15)

                            clamps =
                                List.map
                                    (\( id, at ) -> Plan.distance Plan.centre (apply (posed s id) at) - Split.splitRadius - 0.12)
                                    Split.pads

                            touching gap =
                                abs gap < 0.01

                            clear gap =
                                gap > 0.05
                        in
                        if
                            (if Logic.main_ s == Stopped then
                                touching braked

                             else
                                clear braked
                            )
                                && List.all
                                    (if Logic.splitHeld s then
                                        touching

                                     else
                                        clear
                                    )
                                    clamps
                        then
                            Nothing

                        else
                            Just ( name, braked, clamps )
                in
                Expect.equal [] (List.filterMap wrong states)
        ]
