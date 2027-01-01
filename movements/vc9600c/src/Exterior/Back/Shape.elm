module Exterior.Back.Shape exposing (arc, at, hand, mirrored, sector, slot)

{-| Points and outlines of the back face. Radii in millimetres; angles are degrees clockwise from 12 as seen
from the back.
-}


type alias Point =
    ( Float, Float )


{-| A point seen from the back, x right and y up, in model coordinates. The only mirroring of this face.
-}
mirrored : Point -> Point
mirrored ( x, y ) =
    ( -x, y )


at : Point -> Float -> Float -> Point
at ( cx, cy ) r a =
    let
        ( x, y ) =
            mirrored ( r * sin (degrees a), r * cos (degrees a) )
    in
    ( cx + x, cy + y )


arc : Point -> Float -> Float -> Float -> List Point
arc centre r from to =
    let
        n =
            max 2 (ceiling (abs (to - from) / 4))
    in
    List.map (\i -> at centre r (from + (to - from) * toFloat i / toFloat n)) (List.range 0 n)


{-| Part of a ring, as a closed outline.
-}
sector : Point -> { inner : Float, outer : Float, from : Float, to : Float } -> List Point
sector centre s =
    arc centre s.outer s.from s.to ++ arc centre s.inner s.to s.from


{-| A curved channel with round ends; `from` and `to` are the centres of the ends.
-}
slot : Point -> { inner : Float, outer : Float, from : Float, to : Float } -> List Point
slot about s =
    let
        middle =
            (s.inner + s.outer) / 2

        half =
            (s.outer - s.inner) / 2

        cap end start =
            List.map (\i -> at (at about middle end) half (start + 22.5 * toFloat i)) (List.range 1 7)
    in
    arc about s.outer s.from s.to
        ++ cap s.to s.to
        ++ arc about s.inner s.to s.from
        ++ cap s.from (s.from + 180)


{-| A tapering blade towards 12, `from` its foot in the hub to its tip.
-}
hand : { from : Float, length : Float, root : Float, tip : Float } -> List Point
hand h =
    let
        foot =
            h.root + (h.tip - h.root) * h.from / h.length
    in
    [ ( -foot / 2, h.from ), ( foot / 2, h.from ), ( h.tip / 2, h.length ), ( -h.tip / 2, h.length ) ]
