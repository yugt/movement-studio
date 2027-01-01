module TourbillonTest exposing (suite)

import Base.Tourbillon as Tourbillon
import Base.Tourbillon.Cage as Cage
import Base.Tourbillon.Escapement as Escapement
import Base.Tourbillon.Geometry as G
import Cad.Solid as Solid exposing (Solid(..))
import Expect
import Gear exposing (Point)
import Model exposing (Part)
import Test exposing (Test, describe, test)



-- Plane polygons


rotate : Float -> Point -> Point
rotate a ( x, y ) =
    ( x * cos a - y * sin a, x * sin a + y * cos a )


add : Point -> Point -> Point
add ( x, y ) ( u, v ) =
    ( x + u, y + v )


distance : Point -> Point -> Float
distance ( x, y ) ( u, v ) =
    sqrt ((u - x) ^ 2 + (v - y) ^ 2)


edges : List Point -> List ( Point, Point )
edges loop =
    List.map2 Tuple.pair loop (List.drop 1 loop ++ List.take 1 loop)


fromSegment : Point -> ( Point, Point ) -> Float
fromSegment ( px, py ) ( ( ax, ay ), ( bx, by ) ) =
    let
        t =
            clamp 0 1 (((px - ax) * (bx - ax) + (py - ay) * (by - ay)) / max 1.0e-12 ((bx - ax) ^ 2 + (by - ay) ^ 2))
    in
    distance ( px, py ) ( ax + t * (bx - ax), ay + t * (by - ay) )


inside : List Point -> Point -> Bool
inside loop ( x, y ) =
    let
        crosses ( ( ax, ay ), ( bx, by ) ) =
            (ay > y) /= (by > y) && x < ax + (bx - ax) * (y - ay) / (by - ay)
    in
    modBy 2 (List.length (List.filter crosses (edges loop))) == 1


outlineDistance : List Point -> Point -> Float
outlineDistance loop p =
    List.foldl (\e best -> min best (fromSegment p e)) 1.0e9 (edges loop)


{-| How far the deepest of `points` lies inside `loop`.
-}
depth : List Point -> List Point -> Float
depth loop points =
    let
        reach =
            List.foldl max 0 (List.map (distance (centre loop)) loop)

        near =
            List.filter (\p -> distance (centre loop) p <= reach) points
    in
    List.foldl (\p worst -> max worst (outlineDistance loop p)) 0 (List.filter (inside loop) near)


centre : List Point -> Point
centre loop =
    let
        n =
            toFloat (List.length loop)
    in
    ( List.sum (List.map Tuple.first loop) / n, List.sum (List.map Tuple.second loop) / n )


dense : List Point -> List Point
dense loop =
    let
        along ( a, b ) =
            let
                n =
                    ceiling (distance a b / 0.01)
            in
            List.map (\i -> ( Tuple.first a + (Tuple.first b - Tuple.first a) * toFloat i / toFloat n, Tuple.second a + (Tuple.second b - Tuple.second a) * toFloat i / toFloat n )) (List.range 0 (n - 1))
    in
    List.concatMap along (edges loop)



-- Escapement over one whole period, two beats


times : List Float
times =
    List.map (\i -> toFloat i / 240 * 2 / G.beatsPerSecond) (List.range 0 240)


wheelOutline : List Point
wheelOutline =
    dense Escapement.toothLoop


{-| The deepest overlap of stones and wheel, with the wheel `ahead` of where it should be.
-}
stonePenetration : Float -> Float
stonePenetration ahead =
    let
        stones =
            List.map Escapement.stoneLoop [ -1, 1 ]

        at t =
            let
                s =
                    G.sample t

                -- the wheel in the lever's frame
                wheel =
                    List.map (rotate (s.escape + ahead - s.fork) >> add (rotate -s.fork ( G.palletSpacing, 0 ))) wheelOutline

                near =
                    List.filter (\( x, _ ) -> x < 0.6) wheel

                one stone =
                    max (depth stone near) (depth wheel (dense stone))
            in
            List.maximum (List.map one stones) |> Maybe.withDefault 0
    in
    List.foldl (\t worst -> max worst (at t)) 0 times


{-| Steel of the lever that the stones do not cover must stay outside the wheel's circle.
-}
steelClearance : Float
steelClearance =
    let
        steel =
            List.filter (\p -> not (List.any (\side -> inside (Escapement.stoneLoop side) p) [ -1, 1 ])) (dense Escapement.forkLoop)

        at t =
            let
                s =
                    G.sample t

                axisInLever =
                    rotate -s.fork ( G.palletSpacing, 0 )
            in
            List.foldl (\p best -> min best (distance axisInLever p - G.escapeRadius)) 1 steel
    in
    List.foldl (\t best -> min best (at t)) 1 times


pinInLever : Float -> Point
pinInLever t =
    let
        s =
            G.sample t

        pin =
            Gear.pointAt ( -G.balanceSpacing, 0 ) G.rollerRadius s.balance
    in
    rotate -s.fork pin


pinClearance : Float -> Float
pinClearance radius =
    let
        at t =
            let
                p =
                    pinInLever t
            in
            if inside Escapement.forkLoop p then
                -radius

            else
                outlineDistance Escapement.forkLoop p - radius
    in
    List.foldl (\t best -> min best (at t)) 1 times



-- The cage against what stands still


type alias Ring =
    { r0 : Float, r1 : Float, z0 : Float, z1 : Float }


fromAxis : Point -> Float
fromAxis =
    distance G.axis


{-| Each primitive of a solid as the ring it sweeps about the cage axis. Cuts are ignored, except a central bore.
-}
rings : Solid -> List Ring
rings solid =
    let
        disc x y r z0 z1 bore =
            let
                d =
                    fromAxis ( x, y )
            in
            [ Ring (max (bore - d) (max 0 (d - r))) (d + r) z0 z1 ]

        polygon loop bore z0 z1 =
            [ Ring
                (if inside loop G.axis then
                    bore

                 else
                    outlineDistance loop G.axis
                )
                (List.foldl (\p best -> max best (fromAxis p)) 0 loop)
                z0
                z1
            ]
    in
    case solid of
        Cylinder c ->
            disc c.x c.y c.radius c.zMin (c.zMin + c.height) c.bore

        Revolve r ->
            List.map2 Tuple.pair r.profile (List.drop 1 r.profile)
                |> List.concatMap (\( ( r0, a ), ( r1, b ) ) -> disc r.x r.y (max r0 r1) (r.z + min a b) (r.z + max a b) 0)

        Prism p ->
            polygon p.outline 0 p.zMin (p.zMin + p.height)

        Profile p ->
            polygon (List.filterMap List.head (List.head p.loops |> Maybe.withDefault []))
                (p.bores |> List.filter (\( c, _ ) -> fromAxis c < 1.0e-6) |> List.map Tuple.second |> List.head |> Maybe.withDefault 0)
                p.zMin
                (p.zMin + p.height)

        Ribbon r ->
            polygon r.outer 0 r.zMin (r.zMin + r.height)

        Fuse items ->
            List.concatMap rings items

        Cut base _ ->
            rings base

        _ ->
            [ Ring 0 100 -100 100 ]


overlap : Ring -> Ring -> Bool
overlap a b =
    min a.z1 b.z1 - max a.z0 b.z0 > 0.001 && min a.r1 b.r1 - max a.r0 b.r0 > 0.001


fixedIds : List String
fixedIds =
    List.map .id Cage.fixed


turningParts : List Part
turningParts =
    List.filter (\p -> not (List.member p.id fixedIds)) Tourbillon.parts


{-| The escape pinion rolls on the fixed wheel.
-}
rolling : Part -> Part -> Bool
rolling fixed turning =
    fixed.id == "tourbillon-fixed-wheel" && turning.id == "tourbillon-escape-wheel"


collisions : List Part -> List ( String, String )
collisions fixed =
    List.concatMap
        (\f ->
            List.filterMap
                (\t ->
                    if not (rolling f t) && List.any (\a -> List.any (overlap a) (rings t.solid)) (rings f.solid) then
                        Just ( f.id, t.id )

                    else
                        Nothing
                )
                turningParts
        )
        fixed


turningRings : List ( String, Ring )
turningRings =
    List.concatMap (\p -> List.map (Tuple.pair p.id) (rings p.solid)) turningParts


offenders : (String -> Ring -> Bool) -> List String
offenders bad =
    List.filterMap
        (\( id, r ) ->
            if bad id r then
                Just id

            else
                Nothing
        )
        turningRings


band : Float -> Float -> Ring -> Bool
band from to r =
    min r.z1 to - max r.z0 from > 0.001


{-| The nearest a solid comes to the axis through `at`.
-}
reaches : Point -> Solid -> Float
reaches at solid =
    case solid of
        Revolve r ->
            distance at ( r.x, r.y ) - (List.maximum (List.map Tuple.first r.profile) |> Maybe.withDefault 0)

        Profile p ->
            outlineDistance (List.filterMap List.head (List.head p.loops |> Maybe.withDefault [])) at

        Fuse items ->
            List.foldl (reaches at >> min) 1.0e9 items

        Cut base _ ->
            reaches at base

        _ ->
            0


suite : Test
suite =
    describe "Tourbillon"
        [ test "the balance gives 21600 beats an hour and the cage turns once a minute, clockwise from the front" <|
            \_ ->
                let
                    beats t =
                        (G.sample t).release

                    turned t =
                        (Tourbillon.angles t).cage
                in
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1.0e-6) 21600 (beats 3600 - beats 0)
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) (-2 * pi) (turned 60)
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) (-2 * pi * 60) (turned 3600)
                    ]
                    ()
        , test "the escape pinion rolls without slip: the wheel turns twelve times the cage against it" <|
            \_ ->
                let
                    ratio t =
                        (Tourbillon.angles t).escape / (Tourbillon.angles t).cage

                    mesh =
                        toFloat G.fixedTeeth / toFloat G.escapePinionLeaves
                in
                Expect.equal [] (List.filter (\t -> abs (ratio t - mesh) > 1.0e-9) [ 0.4, 7.03, 59.9 ])
        , test "the cage stands still while the lever holds the wheel" <|
            \_ ->
                let
                    middle =
                        -- balance at the end of a swing: locked
                        (Tourbillon.angles (1 / G.beatsPerSecond - 0.01)).cage
                in
                Expect.within (Expect.Absolute 1.0e-9) (Tourbillon.angles (1 / G.beatsPerSecond)).cage middle
        , test "the pallet stones never enter the wheel over two beats" <|
            \_ -> stonePenetration 0 |> Expect.atMost 0.003
        , test "a wheel one degree out of step is caught" <|
            \_ -> stonePenetration (degrees -1) |> Expect.greaterThan 0.01
        , test "the lever's steel stays outside the escape wheel" <|
            \_ -> steelClearance |> Expect.greaterThan 0.02
        , test "the impulse jewel passes the fork without entering it" <|
            \_ -> pinClearance G.pinRadius |> Expect.greaterThan 0
        , test "the impulse jewel is in the notch at mid-swing" <|
            \_ ->
                let
                    ( x, y ) =
                        pinInLever (0.5 / G.beatsPerSecond)
                in
                Expect.equal True (x < -1.38 && x > -1.47 && abs y + G.pinRadius < 0.055)
        , test "a jewel twice the size is caught" <|
            \_ -> pinClearance (2 * G.pinRadius) |> Expect.lessThan 0
        , test "the balance turns inside the cage" <|
            \_ ->
                let
                    rim =
                        List.concatMap (.solid >> rings) Escapement.balance
                            |> List.map .r1
                            |> List.maximum
                            |> Maybe.withDefault 100
                in
                Expect.all
                    [ \_ -> rim |> Expect.lessThan (G.pillarRadius - 0.3 - 0.2)
                    , \_ -> Expect.greaterThan (G.cross.z + G.cross.h) (G.balance.z - 0.15)
                    , \_ -> Expect.lessThan G.frontPlate.z (G.balance.z + G.balance.h)
                    ]
                    ()
        , test "nothing carried by the cage meets the fixed wheel or its cock" <|
            \_ -> Expect.equal [] (collisions Cage.fixed)
        , test "a cock set 0.2 lower is caught" <|
            \_ ->
                collisions (List.map (\p -> { p | solid = Solid.raise -0.2 p.solid }) Cage.fixed)
                    |> Expect.notEqual []
        , test "the cage stays in its region and clear of its neighbours" <|
            \_ ->
                let
                    -- coupling wheel of 38 in the drive's plane, third wheel of 96 above the cage
                    coupling =
                        distance G.axis ( 1.16, -7.09 ) - 0.078 * (19 + 0.95)

                    third =
                        distance G.axis ( 1.31, -5.45 ) - 0.13 * (48 + 0.95)
                in
                Expect.all
                    [ \_ -> Expect.equal [] (offenders (\_ r -> r.r1 > 5.3 || r.z0 < 1.3 || r.z1 > 6.9))
                    , \_ -> Expect.equal [] (offenders (\id r -> id /= "tourbillon-drive-wheel" && band 1.85 2.1 r && r.r1 > coupling - 0.05))
                    , \_ -> Expect.equal [] (offenders (\id r -> id /= "tourbillon-cage-pinion" && band 4.3 4.95 r && r.r1 > third))
                    , \_ ->
                        Cage.fixed
                            |> List.filter (\p -> List.any (band 4.3 4.95) (rings p.solid) && reaches ( 1.31, -5.45 ) p.solid < 0.13 * (48 + 0.95))
                            |> List.map .id
                            |> Expect.equal []
                    ]
                    ()
        , test "every part that moves has one pose, still at rest" <|
            \_ ->
                let
                    poses =
                        Tourbillon.pose Model.rest
                in
                Expect.all
                    [ \_ -> Expect.equal (List.sort (List.map .id turningParts)) (List.sort (List.map Tuple.first poses))
                    , \_ -> Expect.equal [] (List.filter (\( _, p ) -> abs p.angle + abs p.x + abs p.y > 1.0e-9) poses)
                    ]
                    ()
        ]
