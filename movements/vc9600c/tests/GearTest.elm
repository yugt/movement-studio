module GearTest exposing (suite)

import Cad.Solid exposing (Solid(..))
import Expect
import Gear
import Test exposing (Test, describe, test)


radius : Gear.Point -> Gear.Point -> Float
radius ( x, y ) ( u, v ) =
    sqrt ((u - x) ^ 2 + (v - y) ^ 2)


outline : Solid -> List Gear.Point
outline solid =
    case solid of
        Profile p ->
            List.head p.loops |> Maybe.withDefault [] |> List.filterMap List.head

        _ ->
            []


suite : Test
suite =
    describe "Gear"
        [ test "a tooth points along the phase and stays between root and tip" <|
            \_ ->
                let
                    points =
                        Gear.toothOutline { teeth = 60, module_ = 0.2, phase = 0.3 } ( 1, 2 )

                    radii =
                        List.map (radius ( 1, 2 )) points

                    tip =
                        List.maximum radii |> Maybe.withDefault 0

                    atPhase =
                        Gear.pointAt ( 1, 2 ) tip 0.3
                in
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1.0e-6) (0.2 * 30.95) tip
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) (0.2 * 28.65) (List.minimum radii |> Maybe.withDefault 0)
                    , \_ -> Expect.equal True (List.any (\p -> radius p atPhase < 1.0e-6) points)
                    ]
                    ()
        , test "the meshing phase puts a gap on the line of centres against a tooth" <|
            \_ ->
                let
                    b =
                        { at = ( Gear.centreDistance 0.2 60 10, 0 ), teeth = 10 }

                    -- The driver has a tooth on the line, so the pinion has a gap there.
                    phase =
                        Gear.meshPhase { at = ( 0, 0 ), teeth = 60, phase = 0 } b

                    halfTeeth =
                        (pi - phase) / (pi / 10)
                in
                Expect.within (Expect.Absolute 1.0e-6) 1 (halfTeeth - 2 * toFloat (floor (halfTeeth / 2)))
        , test "a stepped snail has exact radial steps" <|
            \_ ->
                let
                    solid =
                        Gear.snail { at = ( 0, 0 ), z = 0, height = 1, sectors = 4, bore = 0, radius = \a -> 1 + toFloat (floor (a / (pi / 2))) }

                    atStep =
                        outline solid
                            |> List.filter (\( x, y ) -> abs x < 1.0e-6 && y > 0)
                            |> List.map Tuple.second
                in
                Expect.equal [ 1, 2 ] (List.map (round >> toFloat) atStep)
        , test "a continuous cam has no zero-length edges" <|
            \_ ->
                let
                    points =
                        outline (Gear.snail { at = ( 0, 0 ), z = 0, height = 1, sectors = 1, bore = 0, radius = \a -> 2 + cos a })

                    edges =
                        List.map2 radius points (List.drop 1 points ++ List.take 1 points)
                in
                Expect.equal [] (List.filter (\e -> e < 1.0e-4) edges)
        ]
