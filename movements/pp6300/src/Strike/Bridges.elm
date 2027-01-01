module Strike.Bridges exposing (parts, seats)

{-| The bridges under the strikework's arbors, with their pillars, screws and
jewels, and what the strikework asks of the main plate: pockets for its two
first wheels, bearings for the upper pivots and holes for the staffs that pass
to the other side.
-}

import Cad.Solid exposing (Solid(..))
import Keyless.Winding as Winding
import Kit exposing (Point)
import Layout exposing (Arbor)
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import Strike.Shape exposing (part, post, strip, z)


inferred : String -> Part.Evidence
inferred =
    Part.inferred


at : Arbor -> Point
at a =
    ( a.x, a.y )


level : Strike.Shape.Span
level =
    z 3.4 3.9


type alias Bridge =
    { id : String
    , name : String
    , arms : List (List Point)
    , bearings : List ( Arbor, { radius : Float, hole : Float } )
    , bores : List ( Point, Float ) -- plain holes, with no jewel
    , bosses : List ( Point, Float )
    , pillars : List Point
    }


train : Bridge
train =
    let
        a =
            ( -4.2, 12.2 )

        b =
            ( -5.4, 1.2 )
    in
    { id = "strike-train-bridge"
    , name = "Strike train bridge"
    , arms = [ [ a, at Layout.strike2, at Layout.strikeLifter, b ], [ at Layout.strike2, at Layout.strike3 ] ]
    , bearings =
        [ ( Layout.strikeLifter, { radius = 0.8, hole = 0.25 } )
        , ( Layout.strike2, { radius = 0.65, hole = 0.15 } )
        , ( Layout.strike3, { radius = 0.65, hole = 0.15 } )
        ]
    , bores = []
    , bosses = []
    , pillars = [ a, b ]
    }


barrel : Bridge
barrel =
    let
        a =
            ( 13.4, 6.5 )

        b =
            ( 2.2, 14 )
    in
    { id = "strike-barrel-bridge"
    , name = "Strikework barrel bridge"
    , arms = [ [ a, at Layout.strikeBarrel, b ] ]
    , bearings = []
    , bores = [ ( at Layout.strikeBarrel, 0.78 ), ( ( 9.2, 7.1 ), 0.16 ) ]
    , bosses = [ ( at Layout.strikeBarrel, 1.55 ) ]
    , pillars = [ a, b ]
    }


bridgeSolid : Bridge -> Solid
bridgeSolid b =
    let
        arm points =
            strip level (List.map (\p -> ( p, 0.8 )) points)

        boss ( arbor, size ) =
            Kit.disc (at arbor) level (size.radius + 0.45)
    in
    Cut
        (Kit.union
            (List.map arm b.arms
                ++ List.map boss b.bearings
                ++ List.map (\( p, radius ) -> Kit.disc p level radius) b.bosses
                ++ List.map (\p -> Kit.disc p level 1.1) b.pillars
            )
        )
        (Kit.drill level
            (List.map (\( arbor, size ) -> ( at arbor, size.radius )) b.bearings
                ++ List.map (\p -> ( p, 0.3 )) b.pillars
                ++ b.bores
            )
            ++ Winding.strikeRoom
        )


screwSize : { head : Float, headHeight : Float, shank : Float, length : Float }
screwSize =
    { head = 0.65, headHeight = 0.2, shank = 0.3, length = 1.2 }


screw : Solid
screw =
    Kit.screw screwSize


{-| Bored for the screw that comes up through the bridge.
-}
pillar : Point -> Solid
pillar p =
    Cut (post p (z 3.9 7.3) 0.65) [ Kit.disc p (z 3.8 4.6) 0.3 ]


jewelOf : { radius : Float, hole : Float } -> Solid
jewelOf size =
    Kit.jewel { radius = size.radius, hole = size.hole, z = z 0 0.45 }


partsOf : Bridge -> List Part
partsOf b =
    part b.id b.name Nickel (inferred "the 36-750 bridges are under the calendar work and not visible piece by piece") (bridgeSolid b)
        :: List.concatMap
            (\( i, p ) ->
                [ part (b.id ++ "-pillar-" ++ String.fromInt i) (b.name ++ " pillar") Steel (inferred "") (pillar p)
                , part (b.id ++ "-screw-" ++ String.fromInt i) (b.name ++ " screw") Blued (inferred "") screw
                    |> Part.at (Kit.facing { up = False, turn = 1.1 * toFloat i } ( Tuple.first p, Tuple.second p, level.low ))
                ]
            )
            (List.indexedMap (\i p -> ( i + 1, p )) b.pillars)
        ++ List.map
            (\( arbor, size ) ->
                part ("strike-jewel-" ++ arbor.id ++ "-lower") ("Jewel, " ++ arbor.id ++ ", bridge") Ruby (inferred "size") (jewelOf size)
                    |> Part.at (Pose.move arbor.x arbor.y level.low)
                    |> Part.on arbor.id
            )
            b.bearings


{-| Upper pivots in the plate: a jewel flush with its time face.
-}
upper : List ( Arbor, { radius : Float, hole : Float } )
upper =
    [ ( Layout.strike2, { radius = 0.65, hole = 0.15 } )
    , ( Layout.strike3, { radius = 0.65, hole = 0.15 } )
    , ( Layout.strike4, { radius = 0.65, hole = 0.15 } )
    , ( Layout.governor, { radius = 0.65, hole = 0.15 } )
    , ( Layout.strikeBarrel, { radius = 0.9, hole = 0.3 } )
    ]


upperSpan : Strike.Shape.Span
upperSpan =
    z 7.72 8.1


parts : List Part
parts =
    List.concatMap partsOf [ train, barrel ]
        ++ List.map
            (\( arbor, size ) ->
                part ("strike-jewel-" ++ arbor.id ++ "-upper") ("Jewel, " ++ arbor.id ++ ", plate") Ruby (inferred "size") (Kit.jewel { radius = size.radius, hole = size.hole, z = z 0 0.38 })
                    |> Part.at (Pose.move arbor.x arbor.y upperSpan.low)
                    |> Part.on arbor.id
            )
            upper


{-| Cut these from the main plate (z 7.3 to 8.1).
-}
seats : List Solid
seats =
    let
        through a radius =
            Kit.disc (at a) (z 7.2 8.2) radius

        pocket a radius =
            Kit.disc (at a) (z 7.2 7.5) radius
    in
    pocket Layout.strikeLifter 5.72
        :: pocket Layout.strike2 0.85
        :: through Layout.strikeLifter 0.5
        :: List.concatMap
            (\( a, size ) ->
                [ Kit.disc (at a) (z 7.2 7.75) (max 0.5 (size.hole + 0.4))
                , Kit.disc (at a) (z upperSpan.low 8.2) size.radius
                ]
            )
            upper
        ++ List.map (\p -> Kit.disc p (z 7.2 8.2) 0.25)
            [ ( -10.2, 9.2 ), ( -11.6, 7.9 ), ( -13, 5.1 ) ]
