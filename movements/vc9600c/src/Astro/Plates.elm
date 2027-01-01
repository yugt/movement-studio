module Astro.Plates exposing (bridges, meshes, modulePlate, parts, passage, pivots, plateRadius, pose, screwTargets, served, wheels)

{-| Module plate, bridges, cocks, pillars, screws, pins, jewels and bushes of the astronomical module, made from the
pivots that the civil, calendar and sun works declare. The plate is screwed to the base movement's front bridges.
-}

import Astro.Calendar
import Astro.Civil
import Astro.Plates.Plan as Plan
import Astro.Sun
import Cad.Solid exposing (Solid(..))
import Exterior.Case.Controls as Controls
import Exterior.Case.Links as Links
import Exterior.Case.Shape exposing (polar)
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)
import Plates.Kit as Kit exposing (Bearing(..), Piece, Span)


pose : State -> List ( String, Pose )
pose _ =
    []


pivots : List Pivot
pivots =
    []


wheels : List Wheel
wheels =
    []


meshes : List Mesh
meshes =
    []


{-| The pivots this module bears.
-}
served : List Pivot
served =
    Astro.Civil.pivots ++ Astro.Calendar.pivots ++ Astro.Sun.pivots



-- Depths, inside the bands of docs/DESIGN.md


plateFace : Span
plateFace =
    { from = Layout.moduleBack, to = 8.6 }


bridgeFace : Span
bridgeFace =
    { from = 9.98, to = 10.36 }


plateJewels : Span
plateJewels =
    { from = plateFace.to - 0.22, to = plateFace.to }


bridgeJewels : Span
bridgeJewels =
    { from = bridgeFace.from, to = bridgeFace.from + 0.24 }



-- Module plate


{-| Radius of the plate: the published movement diameter of 36 mm, less the clearance in the case.
-}
plateRadius : Float
plateRadius =
    17.9


{-| Screw into the base: its head sunk in the plate, its end in a base bridge.
-}
plateScrew : { head : Float, shank : Float, floor : Float, tip : Float }
plateScrew =
    { head = 0.45, shank = 0.22, floor = plateFace.to - 0.29, tip = 7.73 }


{-| Where the plate's screws cut their threads in the base: the screw and the reach of its end.
-}
screwTargets : List ( String, Point )
screwTargets =
    List.indexedMap (\i at -> ( "astro.plate-module-screw-" ++ String.fromInt (i + 1), at )) Plan.plateScrews


{-| The slot at the plate's edge for the second-zone corrector's pin (radius 0.3, from radius 18 at rest), which
travels inward when pushed: its bearing, inner end and half width.
-}
passage : { bearing : Float, inner : Float, half : Float }
passage =
    { bearing =
        Controls.correctors
            |> List.filter (\c -> c.serves == Controls.Zone)
            |> List.head
            |> Maybe.map .angle
            |> Maybe.withDefault 0
    , inner = 18 - Links.zoneTravel 0.5 - 0.15
    , half = 0.4
    }


passageCut : Solid
passageCut =
    let
        at radius side =
            let
                ( x, y ) =
                    polar radius passage.bearing

                ( u, v ) =
                    polar side (passage.bearing + 90)
            in
            ( x + u, y + v )
    in
    Gear.plate
        { outline = [ at passage.inner -passage.half, at 18.2 -passage.half, at 18.2 passage.half, at passage.inner passage.half ]
        , holes = []
        , bores = []

        -- under the pin, which stands at 8.5
        , z = 8.4
        , height = 0.4
        }


modulePlate : Piece
modulePlate =
    { id = "astro.plate-module"
    , name = "Module plate"
    , group = "Astro.Plates"
    , level = 82
    , color = Finish.perlage
    , evidence = Inferred
    , source = "36 mm published movement diameter; openings and screw places ours"
    , outline = Gear.circle ( 0, 0 ) plateRadius 120
    , bevel = 0
    , face = plateFace
    , out = 1
    , seat = plateFace.from
    , head = plateScrew.head
    , screws = []
    , cuts =
        passageCut
            :: List.map (\at -> Gear.disc { at = at, z = plateScrew.floor, height = 1, radius = plateScrew.head + 0.03, bore = 0 }) Plan.plateScrews
    , holes =
        List.map (\at -> ( at, plateScrew.shank )) Plan.plateScrews
            ++ List.concatMap (Tuple.first >> Kit.screwHoles) bridges
    }


plateScrewParts : List Part
plateScrewParts =
    List.indexedMap
        (\i ( id, at ) ->
            { id = id
            , name = "Module plate screw " ++ String.fromInt (i + 1)
            , group = "Astro.Plates"
            , solid = Gear.screw { at = at, z = plateScrew.floor, side = 1, head = plateScrew.head, shank = plateScrew.shank, length = plateScrew.floor - plateScrew.tip, slot = 0.4 + 1.9 * toFloat i }
            , color = Finish.blued
            , level = modulePlate.level
            , evidence = Inferred
            , source = "module held to the base; screw places ours"
            }
        )
        screwTargets


{-| Back pivots, one for each place.
-}
platePivots : List Pivot
platePivots =
    served
        |> List.filter (\p -> p.side < 0)
        |> List.foldr
            (\p kept ->
                if List.any (\q -> q.x == p.x && q.y == p.y) kept then
                    kept

                else
                    p :: kept
            )
            []



-- Bridges


piece : Plan.Bridge -> Piece
piece b =
    { id = "astro.plate-" ++ b.id
    , name = b.name
    , group = "Astro.Plates"
    , level = 100
    , color = Finish.brushed
    , evidence = Inferred
    , source = "arrangement after the module photograph (MOVEMENT.md); outline ours"
    , outline = b.outline
    , bevel = 0
    , face = bridgeFace
    , out = 1
    , seat = plateFace.to
    , head = 0.45
    , screws = List.map (\( at, pin ) -> ( at, Just pin )) b.screws
    , cuts = []
    , holes = []
    }


{-| A pivot that ends on the bridge's front face (a roller, a post) needs only the metal under it; one beyond it
stands on a boss; the rest run in the bridge.
-}
runsIn : Pivot -> Bool
runsIn p =
    p.side > 0 && (p.z < bridgeFace.to || (p.jewel && p.z == bridgeFace.to))


edgeDistance : Point -> List Point -> Float
edgeDistance ( x, y ) outline =
    let
        segment ( ax, ay ) ( bx, by ) =
            let
                ( dx, dy ) =
                    ( bx - ax, by - ay )

                t =
                    clamp 0 1 (((x - ax) * dx + (y - ay) * dy) / max 1.0e-12 (dx * dx + dy * dy))
            in
            sqrt ((x - ax - t * dx) ^ 2 + (y - ay - t * dy) ^ 2)
    in
    List.map2 segment outline (List.drop 1 outline ++ List.take 1 outline)
        |> List.minimum
        |> Maybe.withDefault 0


{-| Room for a jewel setting and a web of metal round it; where an opening comes nearer, a brass bush serves.
-}
fitsJewel : Piece -> Pivot -> Bool
fitsJewel b p =
    edgeDistance ( p.x, p.y ) b.outline >= Kit.jewelRadius p + 0.05


bushRadius : Pivot -> Float
bushRadius p =
    p.radius + 0.07


bearing : Piece -> Pivot -> ( Pivot, Bearing )
bearing b p =
    if p.jewel && not (fitsJewel b p) then
        ( { p | jewel = False, radius = bushRadius p }, Inside bridgeJewels )

    else
        ( p, Inside bridgeJewels )


bridges : List ( Piece, List ( Pivot, Bearing ) )
bridges =
    List.map
        (\b ->
            let
                made =
                    piece b
            in
            ( made
            , served
                |> List.filter (\p -> runsIn p && Kit.inside ( p.x, p.y ) b.outline)
                |> List.map (bearing made)
            )
        )
        Plan.bridges


bushes : List Part
bushes =
    bridges
        |> List.concatMap
            (\( b, carried ) ->
                carried
                    |> List.filterMap
                        (\( p, _ ) ->
                            served
                                |> List.filter (\q -> q.id == p.id && q.jewel && not p.jewel)
                                |> List.head
                                |> Maybe.map
                                    (\q ->
                                        { id = "astro.bush-" ++ q.id
                                        , name = "Bush, " ++ q.id
                                        , group = "Astro.Plates"
                                        , solid = Gear.disc { at = ( q.x, q.y ), z = bridgeFace.from, height = bridgeJewels.to - bridgeFace.from, radius = p.radius, bore = q.radius + 0.01 }
                                        , color = Finish.brushedGold
                                        , level = b.level
                                        , evidence = Inferred
                                        , source = "bearing for a declared pivot where a jewel setting has no room"
                                        }
                                    )
                        )
            )


{-| A boss on a bridge for what turns round a pivot above it (the zodiac disc), pressed in over the jewel.
-}
bosses : List Part
bosses =
    served
        |> List.filter (\p -> p.side > 0 && p.z > bridgeFace.to)
        |> List.map
            (\p ->
                let
                    tube from to radius =
                        Gear.disc { at = ( p.x, p.y ), z = from, height = to - from, radius = radius, bore = 0.6 }
                in
                { id = "astro.boss-" ++ p.id
                , name = "Zodiac disc boss"
                , group = "Astro.Plates"
                , solid = Gear.union [ tube bridgeJewels.to bridgeFace.to 0.75, tube bridgeFace.to 10.73 (p.radius - 0.01) ]
                , color = Finish.steel
                , level = 105
                , evidence = Inferred
                , source = "carries the zodiac disc; ours"
                }
            )


parts : List Part
parts =
    Kit.parts modulePlate (List.map (\p -> ( p, Inside plateJewels )) platePivots)
        ++ plateScrewParts
        ++ List.concatMap (\( b, carried ) -> Kit.parts b carried) bridges
        ++ bushes
        ++ bosses
