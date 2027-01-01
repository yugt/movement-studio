module Plates.Kit exposing
    ( Bearing(..)
    , Piece
    , Screw
    , Span
    , bearingParts
    , bores
    , inside
    , jewelRadius
    , parts
    , screwHoles
    , screwTip
    )

{-| Plates, bridges and cocks from the pivots they carry. A plate is a `Piece`; the holes, jewels, bosses,
screws, pillars and steady pins are worked out from the pivots given to it and from its screw places.
-}

import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Model exposing (Evidence(..), Part, Pivot)


type alias Span =
    { from : Float, to : Float }


{-| A screw through a piece and its pillar into the plate below, and the steady pin beside it.
-}
type alias Screw =
    ( Point, Maybe Point )


{-| `face` is the piece's own depth, `out` the side its screw heads show on (-1 back, 1 front) and `seat` the face
of the plate it stands on: its pillars fill the gap. `cuts` are openings and sinks, `head` the screw head radius.
-}
type alias Piece =
    { id : String
    , name : String
    , group : String
    , level : Int
    , color : Int
    , evidence : Evidence
    , source : String
    , outline : List Point
    , bevel : Float
    , face : Span
    , out : Int
    , seat : Float
    , head : Float
    , screws : List Screw
    , cuts : List Solid
    , holes : List ( Point, Float )
    }


{-| How a pivot is borne: in a hole of the plate (`Inside`, with the jewel's own depth), or on a boss that reaches
from a face of the plate to the arbor's end.
-}
type Bearing
    = Inside Span
    | Boss


shankRadius : Float
shankRadius =
    0.22


pinRadius : Float
pinRadius =
    0.18


{-| A jewel's endstone on a boss.
-}
stone : Float
stone =
    0.12


jewelRadius : Pivot -> Float
jewelRadius p =
    max 0.45 (p.radius + 0.28)


{-| Even-odd rule.
-}
inside : Point -> List Point -> Bool
inside ( x, y ) outline =
    let
        crosses ( ax, ay ) ( bx, by ) =
            (ay > y) /= (by > y) && x < ax + (y - ay) * (bx - ax) / (by - ay)
    in
    List.map2 crosses outline (List.drop 1 outline ++ List.take 1 outline)
        |> List.filter identity
        |> List.length
        |> modBy 2
        |> (==) 1


{-| +1 towards the side the piece shows, and the face there and at the back of it.
-}
sides : Piece -> { sign : Float, shown : Float, hidden : Float }
sides p =
    if p.out < 0 then
        { sign = -1, shown = p.face.from, hidden = p.face.to }

    else
        { sign = 1, shown = p.face.to, hidden = p.face.from }


headDepth : Piece -> Float
headDepth p =
    0.6 * p.head + 0.02


{-| Where the screw ends, a little way into the plate below.
-}
screwTip : Piece -> Float
screwTip p =
    p.seat - (sides p).sign * 0.4


{-| The holes a piece's screws need in the plate below it.
-}
screwHoles : Piece -> List ( Point, Float )
screwHoles p =
    List.map (\( at, _ ) -> ( at, shankRadius )) p.screws


{-| Round holes of a piece's extruded profile.
-}
bores : Piece -> List ( Pivot, Bearing ) -> List ( Point, Float )
bores p pivots =
    p.holes
        ++ screwHoles p
        ++ List.filterMap (\( _, pin ) -> Maybe.map (\at -> ( at, pinRadius )) pin) p.screws
        ++ List.filterMap
            (\( pivot, bearing ) ->
                case bearing of
                    Inside _ ->
                        Just
                            ( ( pivot.x, pivot.y )
                            , if pivot.jewel then
                                jewelRadius pivot

                              else
                                pivot.radius
                            )

                    Boss ->
                        Nothing
            )
            pivots


disc : Point -> Float -> Float -> Float -> Float -> Solid
disc at radius bore from to =
    Gear.disc { at = at, z = from, height = to - from, radius = radius, bore = bore }


{-| End shake between an arbor and the endstone over it.
-}
shake : Float
shake =
    0.04


{-| The endstone of a boss, from the arbor's end towards the piece; nothing for a pivot within the shake of its face.
-}
stoneSpan : Piece -> Pivot -> Span
stoneSpan p pivot =
    if pivot.z > p.face.to then
        let
            end =
                max p.face.to (pivot.z - shake)
        in
        { from = max p.face.to (end - stone), to = end }

    else
        let
            end =
                min p.face.from (pivot.z + shake)
        in
        { from = end, to = min p.face.from (end + stone) }


{-| A post or hub from the nearer face of the piece to the arbor's end, or to the back of its endstone.
-}
bossSolid : Piece -> Pivot -> List Solid
bossSolid p pivot =
    let
        end =
            if pivot.jewel then
                stoneSpan p pivot

            else
                { from = pivot.z, to = pivot.z }

        ( from, to ) =
            if pivot.z > p.face.to then
                ( p.face.to, end.from )

            else
                ( end.to, p.face.from )
    in
    if to - from > 0.001 then
        [ disc ( pivot.x, pivot.y )
            (if pivot.jewel then
                max 0.28 pivot.radius

             else
                pivot.radius
            )
            0
            from
            to
        ]

    else
        []


plate : Piece -> List ( Pivot, Bearing ) -> Solid
plate p pivots =
    let
        { sign, shown } =
            sides p

        slab =
            Gear.bridge
                { outline = p.outline
                , corner = 0.25
                , bevel = p.bevel
                , bores = bores p pivots
                , z = p.face.from
                , height = p.face.to - p.face.from
                }

        bosses =
            List.concatMap
                (\( pivot, bearing ) ->
                    case bearing of
                        Boss ->
                            bossSolid p pivot

                        Inside _ ->
                            []
                )
                pivots

        seats =
            List.map
                (\( at, _ ) ->
                    disc at (p.head + 0.03) 0 (min (shown - sign * headDepth p) (shown + sign * 0.1)) (max (shown - sign * headDepth p) (shown + sign * 0.1))
                )
                p.screws

        body =
            if List.isEmpty bosses then
                slab

            else
                Fuse (slab :: bosses)
    in
    if List.isEmpty seats && List.isEmpty p.cuts && List.isEmpty bosses then
        body

    else
        Cut body (p.cuts ++ seats)


part : Piece -> String -> String -> Int -> Evidence -> String -> Solid -> Part
part p id name color evidence source solid =
    { id = id, name = name, group = p.group, solid = solid, color = color, level = p.level, evidence = evidence, source = source }


screwParts : Piece -> List Part
screwParts p =
    let
        { sign, shown, hidden } =
            sides p

        floor_ =
            shown - sign * headDepth p

        one i (( at, pin ) as s) =
            let
                number =
                    String.fromInt (i + 1)

                gap =
                    ( min hidden p.seat, max hidden p.seat )

                pillar =
                    case pin of
                        Just beside ->
                            Gear.lever
                                { path = [ ( at, 1.1 ), ( beside, 0.6 ) ]
                                , bores = [ ( at, shankRadius ), ( beside, pinRadius ) ]
                                , z = Tuple.first gap
                                , height = Tuple.second gap - Tuple.first gap
                                }

                        Nothing ->
                            disc at 0.55 shankRadius (Tuple.first gap) (Tuple.second gap)

                steady =
                    case pin of
                        Just beside ->
                            let
                                middle =
                                    (p.face.from + p.face.to) / 2

                                into =
                                    hidden - sign * 0.35
                            in
                            [ part p (p.id ++ "-pin-" ++ number) (p.name ++ ", steady pin " ++ number) Finish.steel Inferred "locates the bridge on its pillar" (disc beside pinRadius 0 (min middle into) (max middle into)) ]

                        Nothing ->
                            []
            in
            [ part p
                (p.id ++ "-screw-" ++ number)
                (p.name ++ ", screw " ++ number)
                Finish.steel
                p.evidence
                p.source
                (Gear.screw { at = at, z = floor_, side = p.out, head = p.head, shank = shankRadius, length = abs (floor_ - screwTip p), slot = 0.5 + 2.1 * toFloat i + Tuple.first at })
            , part p (p.id ++ "-pillar-" ++ number) (p.name ++ ", pillar " ++ number) Finish.brushed Inferred "pillar to the plate below" pillar
            ]
                ++ steady
    in
    List.concat (List.indexedMap one p.screws)


{-| The jewels, ruby bearings in the plate or endstones on its bosses.
-}
bearingParts : Piece -> List ( Pivot, Bearing ) -> List Part
bearingParts p =
    List.filterMap
        (\( pivot, bearing ) ->
            let
                at =
                    ( pivot.x, pivot.y )

                made solid =
                    Just (part p ("jewel-" ++ pivot.id) ("Jewel, " ++ pivot.id) Finish.ruby Inferred "bearing for a declared pivot" solid)
            in
            if not pivot.jewel then
                Nothing

            else
                case bearing of
                    Inside span ->
                        made (Gear.jewel { at = at, z = span.from, height = span.to - span.from, radius = jewelRadius pivot, bore = pivot.radius + 0.02, side = p.out })

                    Boss ->
                        let
                            span =
                                stoneSpan p pivot
                        in
                        made (disc at (max 0.28 pivot.radius) 0 span.from span.to)
        )


{-| A piece with its jewels, screws, pillars and pins.
-}
parts : Piece -> List ( Pivot, Bearing ) -> List Part
parts p pivots =
    part p p.id p.name p.color p.evidence p.source (plate p pivots)
        :: bearingParts p pivots
        ++ screwParts p
