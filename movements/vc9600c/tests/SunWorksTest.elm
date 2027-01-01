module SunWorksTest exposing (suite)

import Astro.Sun
import Astro.Sun.Cam as Cam exposing (Track)
import Astro.Sun.Motion as Motion
import Astro.Sun.Parts as Parts exposing (Body)
import Astro.Sun.Plan as Plan
import Dict
import Expect exposing (FloatingPointTolerance(..))
import Exterior.Discs as Discs
import Layout
import Model exposing (State)
import Set
import Show
import Test exposing (Test, describe, test)


at : Float -> State
at civil =
    let
        rest =
            Model.rest
    in
    { rest | civil = civil }


{-| Instants through a year from rest, at every time of day.
-}
year : List State
year =
    List.map (\i -> at (Model.rest.civil + toFloat i * 1.37)) (List.range 0 266)


worst : (State -> Float) -> (State -> Float) -> List State -> Float
worst shown reference states =
    let
        off s =
            let
                d =
                    shown s - reference s
            in
            abs (d - 360 * toFloat (round (d / 360)))
    in
    List.foldl (\s w -> max w (off s)) 0 states


{-| Name, reading, reference and the allowed error in degrees of the display.

The equation's limit is 0.5 seconds of time, declination's 0.05 degree of arc. Culmination is allowed 1.6 degrees
(16 s): it rides the equation's arbor, while `Show` holds noon's value all day. Height, sunrise and sunset are
readings of a day joined from noon to noon, against `Show`'s step at midnight. The zodiac disc runs with the
mean sun, up to 1.9 degrees from the true one.

-}
displays : List ( String, ( State -> Float, State -> Float ), Float )
displays =
    [ ( "equation", ( Motion.equation, Show.equation ), 0.05 )
    , ( "culmination", ( Motion.culmination, Show.culmination ), 1.6 )
    , ( "height", ( Motion.height, Show.height ), 0.25 )
    , ( "declination", ( Motion.declination, Show.declination ), 0.05 )
    , ( "sunrise", ( Motion.sunrise, Show.sunrise ), 0.3 )
    , ( "sunset", ( Motion.sunset, Show.sunset ), 0.3 )
    , ( "day length", ( Motion.dayLength, Show.dayLength ), 0.5 )
    , ( "sun position", ( Motion.sunPosition, Show.sunPosition ), 1.0e-6 )
    , ( "zodiac", ( Motion.zodiac, Show.zodiac ), 2.0 )
    ]


tracks : List ( String, Track )
tracks =
    [ ( "equation", Motion.equationTrack )
    , ( "height", Motion.heightTrack )
    , ( "sunrise", Motion.sunriseTrack )
    , ( "sunset", Motion.sunsetTrack )
    , ( "day length", Motion.dayLengthTrack )
    ]


teethOf : String -> Float
teethOf id =
    Astro.Sun.wheels
        |> List.filter (\w -> w.id == id)
        |> List.head
        |> Maybe.map (.teeth >> toFloat)
        |> Maybe.withDefault 0


turns : State -> Dict.Dict String Float
turns s =
    Dict.fromList (List.map (\( id, p ) -> ( id, p.angle )) (Astro.Sun.pose s))


turnOf : Dict.Dict String Float -> String -> Float
turnOf angles id =
    Dict.get id angles |> Maybe.withDefault 0


distanceToBar : ( Float, Float ) -> ( Float, Float ) -> ( Float, Float ) -> Float
distanceToBar ( px, py ) ( ax, ay ) ( bx, by ) =
    let
        ( dx, dy ) =
            ( bx - ax, by - ay )

        t =
            if dx == 0 && dy == 0 then
                0

            else
                clamp 0 1 (((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy))
    in
    sqrt ((px - ax - t * dx) ^ 2 + (py - ay - t * dy) ^ 2)


{-| Room between two bodies in plan; bars that cross have none.
-}
room : Body -> Body -> Float
room p q =
    let
        side ( ax, ay ) ( bx, by ) ( cx, cy ) =
            (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)

        cross =
            side p.a p.b q.a * side p.a p.b q.b < 0 && side q.a q.b p.a * side q.a q.b p.b < 0

        apart =
            if cross then
                0

            else
                List.foldl min
                    1.0e9
                    [ distanceToBar p.a q.a q.b
                    , distanceToBar p.b q.a q.b
                    , distanceToBar q.a p.a p.b
                    , distanceToBar q.b p.a p.b
                    ]
    in
    apart - p.radius - q.radius


{-| Pairs that are meant to touch: meshing wheels, a lever on its stud, and the pipes nested on the year wheel's
axis.
-}
intended : Set.Set ( String, String )
intended =
    let
        arborOf id =
            Astro.Sun.wheels |> List.filter (\w -> w.id == id) |> List.head |> Maybe.map .arbor

        meshing =
            List.filterMap (\( a, b ) -> Maybe.map2 Tuple.pair (arborOf a) (arborOf b)) Astro.Sun.meshes

        axis =
            [ "astro.sun-earth-pin", "astro.sun-equation-pipe", "astro.sun-height-pipe", "astro.sun-year-stud" ]

        studs =
            [ ( "astro.sun-equation-lever", "astro.sun-front-stud" )
            , ( "astro.sun-height-lever", "astro.sun-front-stud" )
            , ( "astro.sun-sunrise-lever", "astro.sun-sunrise-stud" )
            , ( "astro.sun-sunset-lever", "astro.sun-sunset-stud" )
            , ( "astro.sun-day-length-lever", "astro.sun-day-length-stud" )
            ]

        both ( a, b ) =
            [ ( a, b ), ( b, a ) ]
    in
    Set.fromList (List.concatMap both (meshing ++ studs) ++ List.concatMap (\a -> List.map (Tuple.pair a) axis) axis)


{-| The first pair of different parts, sharing a depth, closer than 0.02 in plan.
-}
collisions : State -> List ( String, String )
collisions s =
    let
        list =
            Parts.bodies s

        touches p q =
            (p.owner < q.owner)
                && (min p.to q.to - max p.from q.from > 0.001)
                && not (Set.member ( p.owner, q.owner ) intended)
                && (room p q < 0.02)
    in
    List.concatMap (\p -> List.map (\q -> ( p.owner, q.owner )) (List.filter (touches p) list)) list


suite : Test
suite =
    describe "Sun works"
        [ test "the lugs of the front rings stay in their slots and out of each other's way all year" <|
            \_ ->
                let
                    rest =
                        Model.rest

                    days =
                        List.map (\i -> { rest | civil = rest.civil + toFloat i }) (List.range 0 730)

                    swings ( lug, shown ) s =
                        shown s - shown rest

                    outside ( lug, shown ) =
                        List.filter
                            (\s -> swings ( lug, shown ) s < lug.least - 0.2 || swings ( lug, shown ) s > lug.most + 0.2)
                            days

                    azimuth ( lug, shown ) s =
                        shown s + lug.bearing

                    apart a b =
                        abs (a - b - 360 * toFloat (round ((a - b) / 360)))

                    rise =
                        ( Plan.lugs.sunrise, Motion.sunrise )

                    set =
                        ( Plan.lugs.sunset, Motion.sunset )

                    day =
                        ( Plan.lugs.dayLength, Motion.dayLength )

                    -- the sunset post stands where the day-length ear passes under it, the sunrise post where
                    -- both others' ears do
                    met =
                        List.filter
                            (\s -> List.any (\( a, b ) -> apart (azimuth a s) (azimuth b s) < 1.5) [ ( rise, set ), ( rise, day ), ( set, day ) ])
                            days
                in
                Expect.equal ( [], 0 ) ( List.concatMap (outside >> List.map .civil) [ rise, set, day ] |> List.take 3, List.length met )
        , test "the tropical train's whole teeth give a year 10 s longer than the tropical one" <|
            \_ ->
                let
                    period =
                        teethOf "sun-t1-44"
                            * teethOf "sun-t2-89"
                            * teethOf "sun-year"
                            / (teethOf "sun-day-8" * teethOf "sun-t1-10" * teethOf "sun-t2-13")
                in
                Expect.all
                    [ \_ -> Expect.within (Absolute 1.0e-9) Cam.yearDays period
                    , \_ -> Expect.within (Absolute 1) 10.4 ((period - 365.24219) * 86400)
                    ]
                    ()
        , describe "what the levers give agrees with Show through a year" <|
            List.map
                (\( name, ( shown, reference ), limit ) ->
                    test name <|
                        \_ -> worst shown reference year |> Expect.atMost limit
                )
                displays
        , test "ten years on, the equation is still within 2 seconds of time" <|
            \_ ->
                year
                    |> List.map (\s -> at (s.civil + 3652))
                    |> worst Motion.equation Show.equation
                    |> Expect.atMost 0.2
        , test "a groove cut 0.02 mm out is caught" <|
            \_ ->
                let
                    faulty s =
                        Cam.reading Motion.equationTrack
                            (Cam.contact 0.02 Motion.equationTrack (Cam.yearAngle s.civil))
                in
                worst faulty Show.equation year |> Expect.greaterThan 0.05
        , test "no groove is steeper than 25 degrees of pressure angle" <|
            \_ ->
                Expect.equal [] (List.filter (\( _, t ) -> Cam.pressure t > 25) tracks)
        , test "grooves keep to the wheel and apart from one another on each face" <|
            \_ ->
                let
                    walls t =
                        Tuple.mapBoth (\r -> r - Plan.grooveHalf) (\r -> r + Plan.grooveHalf) (Cam.radii t)

                    apart faces =
                        let
                            sorted =
                                List.sortBy Tuple.first (List.map walls faces)
                        in
                        List.all (\( inner, outer ) -> inner > Plan.yearBore + 0.05 && outer < (97 / 2 - 1.35) * 0.12) sorted
                            && List.all identity (List.map2 (\a b -> Tuple.first b - Tuple.second a > 0.05) sorted (List.drop 1 sorted))
                in
                Expect.equal ( True, True )
                    ( apart [ Motion.equationTrack, Motion.heightTrack ]
                    , apart [ Motion.sunriseTrack, Motion.sunsetTrack, Motion.dayLengthTrack ]
                    )
        , test "every meshing pair of the sun works turns in the ratio of its teeth" <|
            \_ ->
                let
                    s =
                        at (Model.rest.civil + 0.3)

                    angles =
                        turns s

                    wheel id =
                        Astro.Sun.wheels |> List.filter (\w -> w.id == id) |> List.head

                    wrong ( a, b ) =
                        case ( wheel a, wheel b ) of
                            ( Just p, Just q ) ->
                                let
                                    internal =
                                        abs (sqrt ((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) - p.module_ * toFloat (abs (p.teeth - q.teeth)) / 2) < 0.02

                                    sum =
                                        turnOf angles p.arbor
                                            * toFloat p.teeth
                                            + (if internal then
                                                -1

                                               else
                                                1
                                              )
                                            * turnOf angles q.arbor
                                            * toFloat q.teeth
                                in
                                abs sum > 1.0e-6

                            _ ->
                                -- the civil module's wheel
                                a /= "civil-hour-drive"
                in
                Expect.equal [] (List.filter wrong Astro.Sun.meshes)
        , test "the pipes and rings turn by what is read, and the disc by the zodiac" <|
            \_ ->
                let
                    s =
                        at (Model.rest.civil + 100.4)

                    angles =
                        turns s

                    posed =
                        [ ( "astro.sun-equation-pipe", Motion.equation )
                        , ( "astro.sun-equation-pipe", Motion.culmination )
                        , ( "astro.sun-height-pipe", Motion.height )
                        , ( "astro.sun-height-pipe", Motion.declination )
                        , ( "astro.sun-sun-ring", Motion.sunPosition )
                        , ( "astro.sun-sunrise-ring", Motion.sunrise )
                        , ( "astro.sun-sunset-ring", Motion.sunset )
                        , ( "astro.sun-day-length-ring", Motion.dayLength )
                        , ( "astro.disc-zodiac", Motion.zodiac )
                        ]

                    off ( id, reading ) =
                        let
                            d =
                                turnOf angles id + degrees (reading s - reading Model.rest)
                        in
                        abs (d - 2 * pi * toFloat (round (d / (2 * pi)))) > 1.0e-6

                    disc =
                        Discs.discs
                            |> List.filter (\d -> d.id == "astro.disc-zodiac")
                            |> List.map (\d -> ( d.x, d.y ))
                in
                Expect.all
                    [ \_ -> Expect.equal [] (List.map Tuple.first (List.filter off posed))
                    , \_ -> Expect.equal [ Layout.sunAxis ] disc
                    ]
                    ()
        , test "levers, wheels and arbors stay clear of one another through a year" <|
            \_ ->
                List.range 0 30
                    |> List.concatMap (\i -> collisions (at (Model.rest.civil + toFloat i * 12.2)))
                    |> Set.fromList
                    |> Set.toList
                    |> Expect.equal []
        , test "a lever stud moved onto a wheel is caught" <|
            \_ ->
                let
                    stud =
                        Body "astro.sun-front-stud" 8.63 9.95 Plan.t2 Plan.t2 0.25
                in
                Parts.bodies Model.rest
                    |> List.filter (\q -> q.owner == "astro.sun-tropical-2" && room stud q < 0)
                    |> List.isEmpty
                    |> Expect.equal False
        ]
