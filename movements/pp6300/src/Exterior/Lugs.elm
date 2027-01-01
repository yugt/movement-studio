module Exterior.Lugs exposing (parts, pose, pull, retraction, swing)

{-| The two lug pairs the case swivels in, and their latches. Pulling a strap
half draws its spreader outward, which takes both pins of that end out of their
bores in the case; the case then hangs on the two shafts alone, and the springs
put the pins back when the strap is let go.

The model keeps the case still and swings the lugs the other way, so that the
stage's half turn of everything leaves them where they are. Pod outlines and
widths are from the renders (EXT); everything inside is ours.

-}

import Cad.Solid exposing (Solid(..))
import Exterior.Outline as Outline
import Exterior.Tools exposing (alongX, alongY, box)
import Kit exposing (span)
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (State)


{-| The swivel axis runs along y through the middle of the case.
-}
axisZ : Float
axisZ =
    5.35


{-| How far a pin travels.
-}
pull : Float
pull =
    1.1


{-| How far the straps are pulled, 0 to 1, at a point of the turn: out before
the case moves, and back only when it has arrived.
-}
retraction : Float -> Float
retraction turn =
    clamp 0 1 (min turn (1 - turn) / 0.15)


{-| How far round the case is, 0 to 1.
-}
swing : Float -> Float
swing turn =
    clamp 0 1 ((turn - 0.15) / 0.7)


seen : String -> Part.Evidence
seen =
    Part.evidence Part.Photo "EXT"


ours : String -> Part.Evidence
ours =
    Part.inferred


{-| The measured side view of a pod, as height above the mid-plane and y.
-}
podSide : List ( Float, Float )
podSide =
    [ ( 2.89, 23.35 ), ( 2.92, 24.41 ), ( 2.7, 25.69 ), ( 2.25, 26.77 ), ( 1.52, 27.73 ), ( 0.34, 28.79 ), ( -0.72, 29.52 ), ( -1.9, 30.16 ), ( -3.37, 30.86 ), ( -4.97, 31.44 ), ( -5.83, 31.44 ), ( -6.57, 30.96 ), ( -7.2, 30.16 ), ( -7.52, 29.42 ), ( -7.49, 28.85 ), ( -7.01, 28.15 ), ( -6.15, 27.19 ), ( -5.29, 26.01 ), ( -4.65, 24.95 ), ( -4.14, 23.77 ), ( -3.59, 22.5 ), ( -2.32, 22.4 ), ( -0.18, 22.45 ), ( 1.42, 22.4 ), ( 2.38, 22.6 ) ]


{-| `end` is 1 for the lug at twelve and -1 for the one at six.
-}
pod : Float -> Float -> Solid
pod end side =
    let
        outline =
            List.map (\( z, y ) -> ( -(axisZ + z), end * y )) podSide

        ( from, to ) =
            ( min (side * 11.48) (side * 14.75), max (side * 11.48) (side * 14.75) )
    in
    Cut
        (alongX 0
            (Profile
                { loops = [ List.map List.singleton outline ]
                , bores = []
                , zMin = from
                , height = to - from
                , bevel = 0.45
                }
            )
        )
        [ tipCorner end side ]


{-| Seen from the dial, a pod's tip rounds off toward the outside.
-}
tipCorner : Float -> Float -> Solid
tipCorner end side =
    let
        arc =
            Outline.arcPoints ( 12.2, 28.9 ) 2.6 0 90 10

        outline =
            List.map (\( x, y ) -> ( side * x, end * y )) (arc ++ [ ( 16, 28.9 ), ( 16, 32.5 ), ( 12.2, 32.5 ) ])
    in
    Kit.prism (span -3 9) { outline = outline, windows = [], holes = [] }


flip : Float -> ( Float, Float ) -> ( Float, Float )
flip end ( a, b ) =
    ( min (end * a) (end * b), max (end * a) (end * b) )


pins : List Float
pins =
    [ -7, 7 ]


{-| The bridge between the pods: guides for the pins and the spreader, and a
socket for the shaft.
-}
yoke : Float -> Solid
yoke end =
    let
        tier ( y0, y1 ) z half =
            box ( -half, half ) (flip end ( y0, y1 )) z

        bores =
            List.concatMap
                (\x ->
                    [ alongY { x = x, z = axisZ, from = Tuple.first (flip end ( 22.4, 23.4 )), to = Tuple.second (flip end ( 22.4, 23.4 )), radius = 0.62 }
                    , alongY { x = x, z = axisZ, from = Tuple.first (flip end ( 23.3, 25.7 )), to = Tuple.second (flip end ( 23.3, 25.7 )), radius = 0.95 }
                    ]
                )
                pins
    in
    Cut
        (Kit.union
            [ tier ( 22.55, 26.8 ) ( 3.2, 7.4 ) 11.48
            , tier ( 22.9, 26.4 ) ( 7.3, 8.1 ) 9.6
            , tier ( 23.3, 26 ) ( 8, 8.7 ) 7.9
            , tier ( 22.9, 26.4 ) ( 2.5, 3.3 ) 9.6
            ]
        )
        (bores
            ++ [ -- the spreader's way
                 box ( -8.625, 8.625 ) (flip end ( 22.5, 24.45 )) ( 3.775, 6.925 )
               , box ( -3.55, -2.45 ) (flip end ( 23, 28 )) ( 4.75, 5.95 )
               , box ( 2.45, 3.55 ) (flip end ( 23, 28 )) ( 4.75, 5.95 )
               , alongY { x = 0, z = axisZ, from = Tuple.first (flip end ( 22, 25.2 )), to = Tuple.second (flip end ( 22, 25.2 )), radius = 1.2 }
               ]
        )


shaft : Float -> Solid
shaft end =
    let
        ( from, to ) =
            flip end ( 20.2, 25.2 )
    in
    alongY { x = 0, z = axisZ, from = from, to = to, radius = 1.2 }


{-| A latching pin with the collar its spring and spreader bear on.
-}
pin : Float -> Float -> Solid
pin end x =
    let
        bar ( y0, y1 ) radius =
            let
                ( from, to ) =
                    flip end ( y0, y1 )
            in
            alongY { x = x, z = axisZ, from = from, to = to, radius = radius }
    in
    Kit.union [ bar ( 21.3, 23.35 ) 0.6, bar ( 23.3, 23.8 ) 0.9 ]


{-| A bar ahead of both collars, with the two tongues the strap end holds.
-}
spreader : Float -> Solid
spreader end =
    let
        tongue x =
            box ( x - 0.5, x + 0.5 ) (flip end ( 23.2, 27.9 )) ( 4.8, 5.9 )

        hole x radius =
            let
                ( from, to ) =
                    flip end ( 22, 23.6 )
            in
            alongY { x = x, z = axisZ, from = from, to = to, radius = radius }
    in
    Cut (Kit.union [ box ( -8.6, 8.6 ) (flip end ( 22.8, 23.3 )) ( 3.8, 6.9 ), tongue -3, tongue 3 ])
        (hole 0 1.22 :: List.map (\x -> hole x 0.62) pins)


{-| One turn of a pin's spring, as a ring that fills the yoke's bore; three make the spring, and each moves
by its share as the spring closes.
-}
coilWire : Float
coilWire =
    0.13


coil : Solid
coil =
    Revolve
        { x = 0
        , y = 0
        , z = 0
        , profile = Outline.around ( 0.815, 0 ) coilWire 12
        }


coilCount : Int
coilCount =
    3


coilPlace : Float -> Int -> Float
coilPlace retract i =
    let
        from =
            23.8 + retract * pull
    in
    -- the first turn bears on the pin's collar and the last on the bore's end
    from + coilWire + toFloat i * (25.7 - from - 2 * coilWire) / toFloat (coilCount - 1)


strapEnd : Float -> Solid
strapEnd end =
    let
        section =
            List.map (\( z, y ) -> ( -z, end * y ))
                [ ( 7.2, 26.8 ), ( 6.4, 30 ), ( 4.4, 33.4 ), ( 1.9, 32.6 ), ( 3.3, 29.6 ), ( 3.6, 26.8 ) ]
    in
    Cut (alongX 0 (Kit.prism (span -11.3 11.3) { outline = section, windows = [], holes = [] }))
        [ box ( -3.5, -2.5 ) (flip end ( 26, 27.9 )) ( 4.8, 5.9 )
        , box ( 2.5, 3.5 ) (flip end ( 26, 27.9 )) ( 4.8, 5.9 )
        ]


type Motion
    = Fixed
    | Pulled
    | Coil Float Int


type alias Piece =
    { part : Part, end : Float, motion : Motion }


piece : Float -> Motion -> { id : String, name : String, finish : Finish, evidence : Part.Evidence } -> Solid -> Piece
piece end motion o solid =
    Piece (Part.new o solid |> Part.step "lugs") end motion


lug : Float -> String -> String -> List Piece
lug end id name =
    let
        named suffix what finish evidence =
            { id = "lug-" ++ id ++ "-" ++ suffix, name = what ++ ", lug at " ++ name, finish = finish, evidence = evidence }
    in
    [ piece end Pulled (named "strap" "Strap end" (Lacquer 0x000B1634) (seen "width; the rest of the strap is left out")) (strapEnd end)
    , piece end Fixed (named "pod-left" "Left lug pod" Nickel (seen "side outline and width")) (pod end -1)
    , piece end Fixed (named "pod-right" "Right lug pod" Nickel (seen "side outline and width")) (pod end 1)
    , piece end Fixed (named "yoke" "Lug yoke" Nickel (seen "stepped bridge; its inside is ours")) (yoke end)
    , piece end Fixed (named "shaft" "Swivel shaft" Steel (ours "size")) (shaft end)
    , piece end Pulled (named "spreader" "Spreader" Steel (ours "form of the latch")) (spreader end)
    ]
        ++ List.concatMap
            (\( suffix, x ) ->
                let
                    centre =
                        ( x, axisZ )
                in
                piece end Pulled (named ("pin-" ++ suffix) "Latching pin" Steel (ours "form of the latch")) (pin end x)
                    :: List.map
                        (\i ->
                            let
                                ring =
                                    piece end
                                        (Coil (Tuple.first centre) i)
                                        (named ("spring-" ++ suffix ++ "-" ++ String.fromInt (i + 1)) "Pin spring turn" Steel (ours "form of the latch"))
                                        coil
                            in
                            { ring | part = Part.at (coilPose end x (coilPlace 0 i)) ring.part }
                        )
                        (List.range 0 (coilCount - 1))
            )
            [ ( "left", -7 ), ( "right", 7 ) ]


{-| The ring's axis from z to y, at a place along the pin's line.
-}
coilPose : Float -> Float -> Float -> Pose
coilPose end x y =
    Pose.turnAbout ( 0, 0, 0 ) ( 1, 0, 0 ) (-pi / 2)
        |> Pose.andThen (Pose.move x (end * y) axisZ)


pieces : List Piece
pieces =
    lug 1 "12" "twelve" ++ lug -1 "6" "six"


parts : List Part
parts =
    List.map .part pieces


{-| The part's own motion in its lug, then the lug's swing about the case.
-}
pose : State -> List ( String, Pose )
pose state =
    let
        retract =
            retraction state.turn

        swung =
            Pose.turnAbout ( 0, 0, axisZ ) ( 0, 1, 0 ) (-pi * swing state.turn)
    in
    List.map
        (\p ->
            let
                own =
                    case p.motion of
                        Fixed ->
                            Pose.still

                        Pulled ->
                            Pose.move 0 (p.end * retract * pull) 0

                        Coil _ i ->
                            Pose.move 0 (p.end * (coilPlace retract i - coilPlace 0 i)) 0
            in
            ( p.part.id, Pose.andThen swung own )
        )
        pieces
