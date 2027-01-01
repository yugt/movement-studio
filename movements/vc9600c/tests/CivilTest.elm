module CivilTest exposing (suite)

import Astro.Civil as Civil
import Dict
import Expect exposing (FloatingPointTolerance(..))
import Model exposing (Mesh, State, Wheel)
import Show
import Test exposing (Test, describe, test)


{-| Hours after the rest pose and whole hours of the second zone.
-}
cases : List ( Float, Float )
cases =
    List.concatMap (\h -> List.map (Tuple.pair h) [ -12, -5, -1, 0, 1, 7, 12 ])
        [ 0, 1 / 60, 0.5, 1.85, 5, 11.999, 13.5, 24, 100.25, -3.75, 8760.125 ]


state : ( Float, Float ) -> State
state ( h, zone ) =
    let
        rest =
            Model.rest
    in
    { rest | civil = rest.civil + h / 24, zone = zone }


turnOf : String -> State -> Float
turnOf id s =
    Civil.pose s |> Dict.fromList |> Dict.get id |> Maybe.map .angle |> Maybe.withDefault (0 / 0)


{-| What a hand on this part shows, in degrees clockwise: the rest reading less the part's turn.
-}
shows : String -> (State -> Float) -> State -> Float
shows id display s =
    display Model.rest - turnOf id s * 180 / pi


offBy : Float -> Float -> Float
offBy a b =
    let
        turns =
            (a - b) / 360
    in
    abs (turns - toFloat (round turns)) * 360


follows : String -> String -> (State -> Float) -> Test
follows name id display =
    test name <|
        \_ ->
            cases
                |> List.map (\c -> offBy (shows id display (state c)) (display (state c)))
                |> List.maximum
                |> Maybe.withDefault 360
                |> Expect.lessThan 1.0e-4


find : List Wheel -> String -> Maybe Wheel
find wheels id =
    List.head (List.filter (\w -> w.id == id) wheels)


{-| Meshes whose wheels differ in module, do not stand a pitch radius apart or do not share a depth.
-}
badMeshes : List Wheel -> List Mesh -> List Mesh
badMeshes wheels meshes =
    let
        good ( a, b ) =
            case ( find wheels a, find wheels b ) of
                ( Just p, Just q ) ->
                    (p.module_ == q.module_)
                        && (abs (sqrt ((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) - p.module_ * toFloat (p.teeth + q.teeth) / 2) < 1.0e-6)
                        && (min (p.z + p.height) (q.z + q.height) - max p.z q.z > 0.1)

                _ ->
                    False
    in
    List.filter (not << good) meshes


{-| The part that turns with each arbor is named after it, except for the ring's and the pinions' arbors.
-}
teethPassed : List Wheel -> State -> String -> Float
teethPassed wheels s id =
    case find wheels id of
        Just w ->
            toFloat w.teeth * turnOf ("astro." ++ w.arbor) s

        Nothing ->
            0 / 0


{-| Meshes where the teeth that pass on one side differ from those on the other.
-}
slipping : List Wheel -> List Mesh
slipping wheels =
    let
        s =
            state ( 25 / 60, 3 )
    in
    List.filter (\( a, b ) -> not (abs (teethPassed wheels s a + teethPassed wheels s b) < 1.0e-6)) Civil.meshes


{-| Teeth passed as seen from the carrier: sun against planet (external) and planet against ring (internal).
-}
planetSlip : List Wheel -> ( Float, Float )
planetSlip wheels =
    let
        s =
            state ( 25 / 60, 3 )

        relative id =
            case find wheels id of
                Just w ->
                    toFloat w.teeth * (turnOf ("astro." ++ w.arbor) s - turnOf "astro.zone-carrier" s)

                Nothing ->
                    0 / 0

        -- The planet's pose includes the carrier's turn.
        sun =
            relative "zone-sun"

        planet =
            relative "zone-planet"

        ring =
            relative "zone-ring-inside"
    in
    ( abs (sun + planet), abs (planet - ring) )


planted : List Wheel
planted =
    List.map
        (\w ->
            if w.id == "zone-input" then
                { w | teeth = 21 }

            else
                w
        )
        Civil.wheels


suite : Test
suite =
    describe "Astro.Civil"
        [ follows "minute hand" "astro.cannon" Show.minute
        , follows "hour hand" "astro.hour-wheel" Show.hour
        , follows "zone minute hand" "astro.zone-minute" Show.zoneMinute
        , follows "zone 24-hour hand, on the planet carrier" "astro.zone-carrier" Show.zoneHour
        , follows "city disc" "astro.disc-city" Show.city
        , test "the hour hand goes clockwise, 30 degrees an hour" <|
            \_ ->
                (shows "astro.hour-wheel" Show.hour (state ( 1, 0 )) - Show.hour Model.rest)
                    |> Expect.within (Absolute 1.0e-4) 30
        , test "wheels in mesh share module, depth and pitch distance" <|
            \_ -> badMeshes Civil.wheels Civil.meshes |> Expect.equal []
        , test "wheels in mesh pass the same teeth" <|
            \_ -> slipping Civil.wheels |> Expect.equal []
        , test "the planet rolls on sun and ring without slip" <|
            \_ ->
                planetSlip Civil.wheels
                    |> Expect.all
                        [ Tuple.first >> Expect.lessThan 1.0e-6
                        , Tuple.second >> Expect.lessThan 1.0e-6
                        ]
        , test "the city ring runs with the pinion inside it" <|
            \_ ->
                let
                    s =
                        state ( 5, 3 )

                    turned id =
                        case find Civil.wheels id of
                            Just w ->
                                toFloat w.teeth * turnOf ("astro." ++ w.arbor) s

                            Nothing ->
                                0 / 0
                in
                turned "city-pinion" |> Expect.within (Absolute 1.0e-6) (turned "city-ring")
        , test "a wrong tooth count is caught" <|
            \_ ->
                ( badMeshes planted Civil.meshes, slipping planted )
                    |> Expect.equal ( [ ( "zone-local-pinion", "zone-input" ) ], [ ( "zone-local-pinion", "zone-input" ) ] )
        , test "the pipes nest, each inside the next and reaching further forward" <|
            \_ ->
                ( Civil.minutePipe.radius < Civil.hourPipe.radius && Civil.minutePipe.top > Civil.hourPipe.top
                , Civil.zoneMinutePipe.radius < Civil.zoneHourPipe.radius && Civil.zoneMinutePipe.top > Civil.zoneHourPipe.top
                )
                    |> Expect.equal ( True, True )
        , test "every pose moves a part that exists" <|
            \_ ->
                Civil.pose Model.rest
                    |> List.map Tuple.first
                    |> List.filter (\id -> not (List.member id (List.map .id Civil.parts)))
                    |> Expect.equal []
        ]
