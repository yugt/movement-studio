module CageMeshTest exposing (suite)

import Assembly
import Cad.Solid exposing (Solid(..))
import Dict
import Drive
import Expect
import Gear exposing (Point)
import Model exposing (Wheel)
import Test exposing (Test, describe, test)


{-| Read the actual outer tooth profile in the mesh plane, including its
rest phase. The plate windows and bores do not reach the teeth.
-}
outline : Float -> Solid -> List Point
outline z solid =
    case solid of
        Cut body _ ->
            outline z body

        Fuse solids ->
            List.concatMap (outline z) solids

        Profile p ->
            if p.zMin < z && z < p.zMin + p.height then
                List.head p.loops |> Maybe.withDefault [] |> List.concat

            else
                []

        _ ->
            []


type alias Edge =
    ( Point, Point )


crosses : Edge -> Edge -> Bool
crosses ( a, b ) ( c, d ) =
    let
        side ( x, y ) ( u, v ) ( p, q ) =
            (u - x) * (q - y) - (v - y) * (p - x)
    in
    side a b c * side a b d < 0 && side c d a * side c d b < 0


{-| Keep edges within reach of the other wheel's outside circle, allowing
for the full length of the edge. These are external wheels on fixed axes.
-}
edges : Wheel -> Wheel -> List Point -> Float -> List Edge
edges wheel other points angle =
    let
        c =
            cos angle

        s =
            sin angle

        rotate ( x, y ) =
            ( wheel.x + c * (x - wheel.x) - s * (y - wheel.y)
            , wheel.y + s * (x - wheel.x) + c * (y - wheel.y)
            )

        moved =
            List.map rotate points

        near ( ( x, y ), ( u, v ) ) =
            let
                reach =
                    other.module_ * (toFloat other.teeth / 2 + 1) + abs (u - x) + abs (v - y)
            in
            (x - other.x) ^ 2 + (y - other.y) ^ 2 <= reach ^ 2
    in
    List.map2 Tuple.pair moved (List.drop 1 moved ++ List.take 1 moved) |> List.filter near


mesh : String -> String -> String -> Test
mesh cageId mateId matePart =
    test (cageId ++ " clears " ++ mateId ++ " through a full tooth pitch") <|
        \_ ->
            let
                wheel id =
                    List.filter (\w -> w.id == id) Assembly.wheels |> List.head

                afterBeat =
                    Assembly.posesByModule (Drive.advance (1 / 6) 1 Model.rest) |> Dict.fromList

                profile id z =
                    Assembly.parts |> List.filter (\p -> p.id == id) |> List.concatMap (\p -> outline z p.solid)
            in
            case ( wheel cageId, wheel mateId ) of
                ( Just cage, Just mate ) ->
                    let
                        z =
                            (max cage.z mate.z + min (cage.z + cage.height) (mate.z + mate.height)) / 2

                        left =
                            profile cageId z

                        right =
                            profile matePart z

                        -- Interpolate uniformly in angle, not time: the brief
                        -- impulse would otherwise be seriously undersampled.
                        clash offset i =
                            let
                                beats =
                                    360 / toFloat cage.teeth * toFloat i / 100

                                turn id =
                                    Dict.get id afterBeat |> Maybe.map (\p -> p.angle * beats) |> Maybe.withDefault 0

                                other =
                                    edges mate cage right (turn matePart + offset)
                            in
                            edges cage mate left (turn cageId) |> List.any (\e -> List.any (crosses e) other)
                    in
                    Expect.all
                        [ \_ -> List.filter (clash 0) (List.range 0 100) |> Expect.equal []
                        , \_ -> Expect.equal True (clash (pi / toFloat mate.teeth) 0)
                        ]
                        ()

                _ ->
                    Expect.fail "Missing cage mesh"


suite : Test
suite =
    describe "Cage tooth clearance"
        [ mesh "tourbillon-cage-pinion" "third_teeth" "third"
        , mesh "tourbillon-drive-wheel" "chrono-coupling-1" "chrono-coupling-1"
        ]
