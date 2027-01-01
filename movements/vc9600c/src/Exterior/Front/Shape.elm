module Exterior.Front.Shape exposing (Piece, at, box, chamfered, moving, plateTop, prism, red, rod, sector, still, white, yellow)

{-| Shapes and the part record shared by the civil face. Bearings are degrees clockwise from 12.
-}

import Cad.Solid exposing (Solid(..))
import Gear exposing (Point)
import Model exposing (Evidence, Part, State)
import Show


{-| A part and, if it moves, its axis and the angle it shows (degrees clockwise).
-}
type alias Piece =
    { part : Part, motion : Maybe ( Point, State -> Float ) }


still : String -> String -> String -> Int -> Int -> Evidence -> String -> Solid -> Piece
still id name group level color evidence source solid =
    Piece (Part id name group solid color level evidence source) Nothing


{-| Like `still`; the solid is drawn at 12 and set to its angle at `Model.rest`.
-}
moving : Point -> (State -> Float) -> String -> String -> String -> Int -> Int -> Evidence -> String -> Solid -> Piece
moving ( x, y ) angle id name group level color evidence source solid =
    let
        turned =
            Transform
                { x = 0, y = 0, z = 0, rz = Show.front (angle Model.rest), solid = solid }
    in
    Piece
        (Part id name group (Transform { x = x, y = y, z = 0, rz = 0, solid = turned }) color level evidence source)
        (Just ( ( x, y ), angle ))


{-| The dial's top face.
-}
plateTop : Float
plateTop =
    11.36


white : Int
white =
    0x00F1EEE6


red : Int
red =
    0x00E8474C


yellow : Int
yellow =
    0x00DDBE33


{-| The point at `radius` and `bearing` from `centre`.
-}
at : Point -> Float -> Float -> Point
at centre radius bearing =
    Gear.pointAt centre radius (degrees (90 - bearing))


arc : Point -> Float -> Float -> Float -> List Point
arc centre radius from to =
    let
        n =
            max 2 (ceiling (abs (to - from) / 3))
    in
    List.map (\i -> at centre radius (from + (to - from) * toFloat i / toFloat n)) (List.range 0 n)


{-| Outline of a piece of a ring, clockwise from `from` to `to`.
-}
sector : Point -> Float -> Float -> Float -> Float -> List Point
sector centre inner outer from to =
    arc centre outer from to ++ arc centre inner to from


{-| Outline of an upright rectangle.
-}
box : Point -> Float -> Float -> List Point
box ( x, y ) w h =
    [ ( x - w / 2, y - h / 2 ), ( x + w / 2, y - h / 2 ), ( x + w / 2, y + h / 2 ), ( x - w / 2, y + h / 2 ) ]


prism : Float -> Float -> List Point -> Solid
prism z height outline =
    Prism { outline = outline, holes = [], zMin = z, height = height }


{-| A prism whose front edges are bevelled: applied markers and faceted hands.
-}
chamfered : Float -> Float -> Float -> List Point -> Solid
chamfered z height bevel outline =
    Anglage { outline = List.map List.singleton outline, zMin = z, height = height, bevel = bevel }


{-| A tube from `z` up; `bore = 0` is a pin.
-}
rod : Point -> Float -> Float -> Float -> Float -> Solid
rod centre z height radius bore =
    Gear.disc { at = centre, z = z, height = height, radius = radius, bore = bore }
