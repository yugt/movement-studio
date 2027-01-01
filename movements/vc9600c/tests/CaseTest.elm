module CaseTest exposing (suite)

import Astro.Civil as Civil
import Astro.Civil.Plan as Plan
import Base.Chrono.Controls as Chrono
import Base.Stars as Stars
import Base.Strike as Strike
import Cad.Solid exposing (Solid(..))
import Dict
import Drive
import Expect
import Exterior.Case as Case
import Exterior.Case.Controls as Controls exposing (Slide)
import Exterior.Case.Links as Links
import Layout
import Model exposing (Part, State)
import Test exposing (Test, describe, test)


{-| (radius, z) points of the turned parts about the case axis.
-}
turned : Part -> List ( Float, Float )
turned part =
    case part.solid of
        Revolve r ->
            r.profile

        Cut (Revolve r) _ ->
            r.profile

        _ ->
            []


points : List ( Float, Float )
points =
    List.concatMap turned Case.parts


extent : (( Float, Float ) -> Float) -> ( Float, Float )
extent f =
    ( List.minimum (List.map f points) |> Maybe.withDefault 0, List.maximum (List.map f points) |> Maybe.withDefault 0 )


count : String -> Int
count prefix =
    List.length (List.filter (\p -> String.startsWith prefix p.id) Case.parts)


{-| The piece is inside its pocket at both ends of its travel. Travel is anticlockwise, angles clockwise.
-}
stays : Slide -> Bool
stays s =
    List.all (\move -> s.from - move >= s.pocketFrom && s.to - move <= s.pocketTo) [ 0, s.travel ]


moved : State -> String -> Float
moved state id =
    Case.pose state
        |> List.filter (\( found, _ ) -> found == id)
        |> List.map (\( _, p ) -> abs p.angle + abs p.x)
        |> List.sum


rest : State
rest =
    Model.rest


striking : Float -> State
striking seconds =
    { rest | strike = Just { seconds = seconds, hours = 10, quarters = 0, minutes = 10, full = True } }


pusher : String -> Float -> String -> (State -> State) -> Test
pusher name angle lever press =
    test (name ++ " pusher and lever move together, clear the tube and return") <|
        \_ ->
            let
                radial id =
                    Case.parts
                        |> List.filterMap
                            (\part ->
                                case part.solid of
                                    Transform { solid } ->
                                        case solid of
                                            TurnedX r ->
                                                if part.id == id then
                                                    Just r.profile

                                                else
                                                    Nothing

                                            _ ->
                                                Nothing

                                    _ ->
                                        Nothing
                            )
                        |> List.concat

                tube =
                    radial ("case_pusher_tube_" ++ name)

                bore =
                    List.minimum (List.map Tuple.first tube) |> Maybe.withDefault 0

                shoulder =
                    List.maximum (List.map Tuple.second tube) |> Maybe.withDefault 0

                head =
                    radial ("case_pusher_" ++ name) |> List.filter (\( r, _ ) -> r >= bore) |> List.map Tuple.second |> List.minimum |> Maybe.withDefault 0

                check i =
                    let
                        s =
                            Drive.advance (toFloat i / 100) 0 (press rest)

                        parts =
                            Dict.fromList (Case.pose s ++ Chrono.pose s)

                        stroke =
                            sin (pi * toFloat i / 40)

                        close a b =
                            abs (a - b) < 1.0e-9
                    in
                    case ( Dict.get ("case_pusher_" ++ name) parts, Dict.get lever parts ) of
                        ( Just button, Just arm ) ->
                            close button.x (-0.1 * stroke * sin (degrees angle))
                                && close button.y (-0.1 * stroke * cos (degrees angle))
                                && close arm.angle (-0.07 * stroke)
                                && shoulder
                                > 0
                                && head
                                - sqrt (button.x ^ 2 + button.y ^ 2)
                                > shoulder

                        _ ->
                            False
            in
            List.filter (not << check) (List.range 0 40) |> Expect.equal []


suite : Test
suite =
    describe "Case"
        [ test "front crystal to back is the published height" <|
            \_ ->
                let
                    ( low, high ) =
                        extent Tuple.second
                in
                (high - low) |> Expect.within (Expect.Absolute 0.001) Layout.caseHeight
        , test "the bezel is the published diameter" <|
            \_ -> Tuple.second (extent Tuple.first) |> Expect.within (Expect.Absolute 0.001) Layout.caseRadius
        , test "eight back screws, eight correctors, two push-pieces with tubes, four lugs" <|
            \_ ->
                List.map count [ "case_screw_", "case_corrector_", "case_pusher_", "case_lug_" ]
                    |> Expect.equal [ 8, 8, 4, 4 ]
        , test "the strap can be hidden alone" <|
            \_ ->
                Case.parts
                    |> List.all (\p -> (p.group == "Strap") == (String.startsWith "case_strap_" p.id && not (String.startsWith "case_strap_bar" p.id) || String.startsWith "case_stitch" p.id))
                    |> Expect.equal True
        , test "slides stay in their pockets" <|
            \_ -> Expect.equal True (List.all stays Controls.slides)
        , pusher "upper" 300.3 "chrono-split-pusher-lever" Drive.chronoSplit
        , pusher "lower" 255.2 "chrono-pusher-lever" Drive.chronoPush
        , test "planted fault: a longer travel leaves the pocket" <|
            \_ ->
                List.any (\s -> stays { s | travel = s.travel + 10 }) Controls.slides
                    |> Expect.equal False
        , test "the repeater slide is pushed as the strike starts and comes back with the shaft" <|
            \_ ->
                ( moved rest "case_repeater_slide"
                , moved (striking 0.8) "case_repeater_slide" > moved (striking 8) "case_repeater_slide"
                , moved (striking 8) "case_repeater_slide" > 0.01
                )
                    |> Expect.equal ( 0, True, True )
        , test "the crown pulls out and the selector follows the hours-only setting" <|
            \_ ->
                ( moved { rest | crown = 1 } "case_crown" > 0.5, moved { rest | hoursOnly = True } "case_selector_hm" > 0.01 )
                    |> Expect.equal ( True, True )
        , links
        ]


type alias Point =
    ( Float, Float )


{-| Corners of a flat part's solid, as drawn.
-}
corners : Solid -> List Point
corners solid =
    case solid of
        Prism p ->
            p.outline

        Profile p ->
            List.concat (List.concat p.loops)

        Cut first _ ->
            corners first

        Fuse all ->
            List.concatMap corners all

        _ ->
            []


outline : List Part -> String -> List Point
outline parts id =
    List.concatMap (.solid >> corners) (List.filter (\p -> p.id == id) parts)


posed : List ( String, Model.Pose ) -> String -> List Point -> List Point
posed poses id =
    let
        p =
            Dict.get id (Dict.fromList poses) |> Maybe.withDefault (Model.shift 0 0)
    in
    List.map (\( x, y ) -> ( x * cos p.angle - y * sin p.angle + p.x, x * sin p.angle + y * cos p.angle + p.y ))


dot : Point -> Point -> Float
dot ( a, b ) ( c, d ) =
    a * c + b * d


sub : Point -> Point -> Point
sub ( a, b ) ( c, d ) =
    ( a - c, b - d )


{-| Distance from the face (between the first two corners of `tool`, its third behind it) to the nearest of the
`other` corners that stand before or just behind it. Negative is overlap.
-}
gap : List Point -> List Point -> Float
gap tool other =
    case tool of
        p0 :: p1 :: p2 :: _ ->
            let
                ( tx, ty ) =
                    sub p1 p0

                k =
                    1 / sqrt (tx * tx + ty * ty)

                n0 =
                    ( -ty * k, tx * k )

                n =
                    if dot n0 (sub p2 p0) > 0 then
                        ( ty * k, -tx * k )

                    else
                        n0

                along v =
                    dot ( tx * k, ty * k ) (sub v p0)
            in
            other
                |> List.filter (\v -> along v > 0 && along v < 1 / k && abs (dot n (sub v p0)) < 0.6)
                |> List.map (\v -> dot n (sub v p0))
                |> List.minimum
                |> Maybe.withDefault 99

        _ ->
            -99


touching : Float -> Bool
touching g =
    g >= 0 && g < 0.012


noseGaps : Bool -> String -> String -> (State -> State) -> List Float
noseGaps stemMoves name lever press =
    List.map
        (\i ->
            let
                s =
                    Drive.advance (toFloat i / 100) 0 (press rest)

                stem =
                    if stemMoves then
                        Case.pose s

                    else
                        []
            in
            gap (posed stem ("case_nose_" ++ name) (outline Case.parts ("case_nose_" ++ name)))
                (posed (Chrono.pose s) lever (outline Chrono.parts lever))
        )
        (List.range 0 40)


{-| The finger is the last prism of the repeater slide's solid.
-}
nib : List Point
nib =
    case List.filter (\p -> p.id == "case_repeater_slide") Case.parts |> List.map .solid of
        [ Cut (Fuse pieces) _ ] ->
            List.reverse pieces |> List.head |> Maybe.map corners |> Maybe.withDefault []

        _ ->
            []


struckAt : Int -> Float -> State
struckAt hours seconds =
    { rest | strike = Just { seconds = seconds, hours = hours, quarters = 2, minutes = 7, full = True } }


links : Test
links =
    describe "Links to the mechanisms"
        [ test "the stem ends stay on the chronograph levers through the stroke" <|
            \_ ->
                (noseGaps True "lower" "chrono-pusher-lever" Drive.chronoPush
                    ++ noseGaps True "upper" "chrono-split-pusher-lever" Drive.chronoSplit
                )
                    |> List.filter (not << touching)
                    |> Expect.equal []
        , test "planted fault: a stem that does not move loses its lever" <|
            \_ -> List.any (not << touching) (noseGaps False "lower" "chrono-pusher-lever" Drive.chronoPush) |> Expect.equal True
        , test "the nib never enters the bell crank and drives it from the push to the end of the strike" <|
            \_ ->
                let
                    check s =
                        let
                            face =
                                posed (Case.pose s) "case_repeater_slide" nib

                            angles =
                                List.map (\( x, y ) -> 90 - atan2 y x * 180 / pi) face

                            g =
                                gap face (posed (Strike.pose s) "strike_bell_crank" (outline Strike.parts "strike_bell_crank"))

                            seconds =
                                Maybe.map .seconds s.strike |> Maybe.withDefault 0

                            driving =
                                seconds >= 0.5 && seconds <= 9
                        in
                        g
                            >= 0
                            && (not driving || touching g)
                            && List.all (\a -> a > 131.6 && a < 144.1) angles
                in
                rest
                    :: List.concatMap (\h -> List.map (struckAt h) [ 0, 0.25, 0.5, 0.8, 3, 9, 20, 30 ]) (List.range 1 12)
                    |> List.filter (not << check)
                    |> List.map (\s -> s.strike)
                    |> Expect.equal []
        , test "the selector's peg is at the carriage's rim and turns with it" <|
            \_ ->
                let
                    only =
                        { rest | hoursOnly = True }

                    angle poses id =
                        Dict.get id (Dict.fromList poses) |> Maybe.map .angle

                    rim =
                        outline Strike.parts "strike_selector" |> List.map (\( x, y ) -> sqrt (x * x + y * y)) |> List.maximum
                in
                Expect.all
                    [ \_ -> Maybe.withDefault 0 rim |> Expect.within (Expect.Absolute 0.001) 18
                    , \_ -> angle (Case.pose only) "case_selector_hm" |> Expect.equal (angle (Strike.pose only) "strike_selector")
                    ]
                    ()
        , test "the sidereal corrector ends on the sky chart lever" <|
            \_ ->
                let
                    u =
                        ( sin (degrees Links.siderealReach.angle), cos (degrees Links.siderealReach.angle) )

                    reach =
                        outline Stars.parts "sidereal-corrector-lever" |> List.map (dot u) |> List.maximum |> Maybe.withDefault 0
                in
                Links.siderealReach.radius - reach |> touching |> Expect.equal True
        , test "the zone corrector follows the rocker's button" <|
            \_ ->
                let
                    u =
                        ( sin (degrees 79), cos (degrees 79) )

                    check i =
                        let
                            s =
                                { rest | zone = rest.zone + toFloat i / 20 }

                            button =
                                posed (Civil.pose s) "astro.zone-rocker" [ Plan.rockerButton ]

                            foot =
                                Dict.get "case_corrector_2" (Dict.fromList (Case.pose s))
                                    |> Maybe.map (\p -> dot u ( p.x, p.y ))
                                    |> Maybe.withDefault 99

                            across =
                                List.map (dot ( -(Tuple.second u), Tuple.first u )) button
                        in
                        List.all (\b -> touching (17.851 + foot - (dot u b + 0.35))) button
                            && List.all (\v -> v > -0.3 && v < 1.1) across
                in
                List.filter (not << check) (List.range 0 20) |> Expect.equal []
        , test "the pusher spring closes from its head end and its turns never meet" <|
            \_ ->
                let
                    s =
                        Drive.advance 0.2 0 (Drive.chronoPush rest)

                    travel i =
                        moved s ("case_push_spring_lower_" ++ String.fromInt i)
                in
                List.map travel [ 0, 3 ]
                    |> Expect.equal [ 0, moved s "case_pusher_lower" ]
        ]
