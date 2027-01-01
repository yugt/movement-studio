module CaseTest exposing (suite)

import Cad.Solid exposing (Solid(..))
import Expect
import Exterior.Case as Case
import Exterior.Case.Controls as Controls exposing (Slide)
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
        , test "planted fault: a longer travel leaves the pocket" <|
            \_ ->
                List.any (\s -> stays { s | travel = s.travel + 10 }) Controls.slides
                    |> Expect.equal False
        , test "the repeater slide is pushed as the strike starts and comes back" <|
            \_ ->
                List.map (\s -> moved s "case_repeater_slide" > 0.05) [ rest, striking 0.8, striking 2 ]
                    |> Expect.equal [ False, True, False ]
        , test "the crown pulls out and the selector follows the hours-only setting" <|
            \_ ->
                ( moved { rest | crown = 1 } "case_crown" > 0.5, moved { rest | hoursOnly = True } "case_selector_hm" > 0.01 )
                    |> Expect.equal ( True, True )
        ]
