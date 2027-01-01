module Exterior.Lettering exposing (Tops(..), arc, glyph, tops, word)

{-| The dials' Roman capitals and figures, drawn as strokes: our own drawing
after the print on the renders. Heights are capital heights in millimetres,
bearings degrees clockwise from twelve, both as the reader of the face sees them.
-}

import Exterior.Outline as Outline exposing (Point)
import Kit.Print exposing (Mark(..))


type Tops
    = Outward
    | Inward


{-| Round the dial's scales the tops point outward down to a little below the
middle, and toward the centre in the lower part.
-}
tops : Float -> Tops
tops bearing =
    let
        b =
            bearing - 360 * toFloat (round (bearing / 360))
    in
    if abs b <= 100 then
        Outward

    else
        Inward


{-| A stroke of a glyph: its weight as a part of the height, and its points with
the height as the unit and x from the glyph's left edge.
-}
type alias Stroke =
    ( Float, List Point )


thick : List Point -> Stroke
thick =
    Tuple.pair 0.17


mid : List Point -> Stroke
mid =
    Tuple.pair 0.12


thin : List Point -> Stroke
thin =
    Tuple.pair 0.075


serif : Float -> Float -> Stroke
serif x y =
    thin [ ( x - 0.12, y ), ( x + 0.12, y ) ]


{-| A stem with its serifs.
-}
stem : Float -> List Stroke
stem x =
    [ thick [ ( x, 0.02 ), ( x, 0.98 ) ], serif x 0.035, serif x 0.965 ]


{-| Part of an ellipse, from and to as bearings.
-}
bow : Point -> Float -> Float -> Float -> Float -> List Point
bow ( x, y ) rx ry from to =
    let
        n =
            max 3 (round (abs (to - from) / 20))
    in
    List.map
        (\i ->
            let
                a =
                    degrees (from + (to - from) * toFloat i / toFloat n)
            in
            ( x + rx * sin a, y + ry * cos a )
        )
        (List.range 0 n)


{-| A ring whose sides are heavier than its top and foot.
-}
oval : Point -> Float -> Float -> List Stroke
oval c rx ry =
    [ thin (bow c rx ry -50 50), thick (bow c rx ry 45 135), thin (bow c rx ry 130 230), thick (bow c rx ry 225 315) ]


{-| Width and strokes.
-}
glyph : Char -> ( Float, List Stroke )
glyph c =
    case c of
        'A' ->
            ( 0.82, [ thin [ ( 0.06, 0 ), ( 0.41, 1 ) ], thick [ ( 0.41, 1 ), ( 0.76, 0 ) ], thin [ ( 0.2, 0.33 ), ( 0.62, 0.33 ) ], serif 0.08 0.035, serif 0.74 0.035 ] )

        'C' ->
            ( 0.72, [ thin (bow ( 0.42, 0.5 ) 0.36 0.47 55 -20), thick (bow ( 0.42, 0.5 ) 0.34 0.47 -20 -160), thin (bow ( 0.42, 0.5 ) 0.36 0.47 -160 -235) ] )

        'D' ->
            ( 0.76, stem 0.15 ++ [ thin [ ( 0.15, 0.965 ), ( 0.36, 0.965 ) ], thin [ ( 0.15, 0.035 ), ( 0.36, 0.035 ) ], thin (bow ( 0.34, 0.5 ) 0.34 0.465 0 45), thick (bow ( 0.34, 0.5 ) 0.34 0.465 40 140), thin (bow ( 0.34, 0.5 ) 0.34 0.465 135 180) ] )

        'E' ->
            ( 0.66, stem 0.15 ++ [ thin [ ( 0.15, 0.965 ), ( 0.6, 0.965 ), ( 0.6, 0.76 ) ], thin [ ( 0.15, 0.51 ), ( 0.45, 0.51 ) ], thin [ ( 0.45, 0.64 ), ( 0.45, 0.38 ) ], thin [ ( 0.15, 0.035 ), ( 0.62, 0.035 ), ( 0.62, 0.25 ) ] ] )

        'È' ->
            let
                ( w, e ) =
                    glyph 'E'
            in
            ( w, mid [ ( 0.24, 1.32 ), ( 0.44, 1.14 ) ] :: e )

        'F' ->
            ( 0.62, stem 0.15 ++ [ thin [ ( 0.15, 0.965 ), ( 0.58, 0.965 ), ( 0.58, 0.76 ) ], thin [ ( 0.15, 0.51 ), ( 0.43, 0.51 ) ], thin [ ( 0.43, 0.64 ), ( 0.43, 0.38 ) ] ] )

        'G' ->
            ( 0.8, [ thin (bow ( 0.42, 0.5 ) 0.36 0.47 55 -20), thick (bow ( 0.42, 0.5 ) 0.34 0.47 -20 -160), thin (bow ( 0.42, 0.5 ) 0.36 0.47 -160 -250), thick [ ( 0.72, 0.4 ), ( 0.72, 0.08 ) ], thin [ ( 0.52, 0.42 ), ( 0.8, 0.42 ) ] ] )

        'H' ->
            ( 0.82, stem 0.15 ++ stem 0.67 ++ [ thin [ ( 0.15, 0.52 ), ( 0.67, 0.52 ) ] ] )

        'I' ->
            ( 0.32, stem 0.16 )

        'J' ->
            ( 0.46, [ thick [ ( 0.3, 0.98 ), ( 0.3, 0.16 ) ], mid (bow ( 0.17, 0.16 ) 0.13 0.15 90 250), serif 0.3 0.965 ] )

        'K' ->
            ( 0.78, stem 0.15 ++ [ thin [ ( 0.17, 0.42 ), ( 0.68, 0.98 ) ], thick [ ( 0.34, 0.6 ), ( 0.7, 0.02 ) ], serif 0.66 0.965, serif 0.68 0.035 ] )

        'L' ->
            ( 0.62, stem 0.15 ++ [ thin [ ( 0.15, 0.035 ), ( 0.58, 0.035 ), ( 0.58, 0.27 ) ] ] )

        'M' ->
            ( 0.98, [ thin [ ( 0.13, 0 ), ( 0.17, 1 ) ], thick [ ( 0.17, 0.99 ), ( 0.49, 0.06 ) ], thin [ ( 0.49, 0.06 ), ( 0.79, 0.99 ) ], thick [ ( 0.8, 1 ), ( 0.85, 0 ) ], serif 0.13 0.035, serif 0.85 0.035, serif 0.13 0.965, serif 0.85 0.965 ] )

        'N' ->
            ( 0.82, [ thin [ ( 0.14, 0 ), ( 0.14, 1 ) ], thick [ ( 0.14, 0.98 ), ( 0.68, 0.02 ) ], thin [ ( 0.68, 0 ), ( 0.68, 1 ) ], serif 0.14 0.035, serif 0.14 0.965, serif 0.68 0.965 ] )

        'O' ->
            ( 0.82, oval ( 0.41, 0.5 ) 0.33 0.47 )

        'P' ->
            ( 0.68, stem 0.15 ++ [ thin [ ( 0.15, 0.965 ), ( 0.38, 0.965 ) ], mid (bow ( 0.36, 0.735 ) 0.26 0.23 0 180), thin [ ( 0.36, 0.505 ), ( 0.15, 0.505 ) ] ] )

        'R' ->
            ( 0.76, stem 0.15 ++ [ thin [ ( 0.15, 0.965 ), ( 0.38, 0.965 ) ], mid (bow ( 0.36, 0.735 ) 0.25 0.23 0 180), thin [ ( 0.36, 0.505 ), ( 0.15, 0.505 ) ], thick [ ( 0.38, 0.5 ), ( 0.7, 0.02 ) ], serif 0.69 0.035 ] )

        'S' ->
            ( 0.62, [ thin (bow ( 0.32, 0.74 ) 0.23 0.23 60 -40), mid (bow ( 0.32, 0.74 ) 0.23 0.23 -40 -120), thick [ ( 0.13, 0.62 ), ( 0.24, 0.53 ), ( 0.42, 0.46 ), ( 0.53, 0.37 ) ], mid (bow ( 0.31, 0.26 ) 0.25 0.23 60 150), thin (bow ( 0.31, 0.26 ) 0.25 0.23 150 250), thin [ ( 0.545, 0.72 ), ( 0.545, 0.95 ) ], thin [ ( 0.065, 0.06 ), ( 0.065, 0.3 ) ] ] )

        'T' ->
            ( 0.72, [ thick [ ( 0.36, 0.02 ), ( 0.36, 0.98 ) ], serif 0.36 0.035, thin [ ( 0.04, 0.965 ), ( 0.68, 0.965 ) ], thin [ ( 0.055, 0.97 ), ( 0.055, 0.74 ) ], thin [ ( 0.665, 0.97 ), ( 0.665, 0.74 ) ] ] )

        'U' ->
            ( 0.8, [ thick [ ( 0.15, 0.98 ), ( 0.15, 0.3 ) ], mid (bow ( 0.4, 0.3 ) 0.25 0.27 270 180), thin (bow ( 0.4, 0.3 ) 0.25 0.27 180 90), thin [ ( 0.65, 0.3 ), ( 0.65, 0.98 ) ], serif 0.15 0.965, serif 0.65 0.965 ] )

        'V' ->
            ( 0.8, [ thick [ ( 0.08, 0.99 ), ( 0.41, 0.01 ) ], thin [ ( 0.41, 0.01 ), ( 0.73, 0.99 ) ], serif 0.1 0.965, serif 0.71 0.965 ] )

        'W' ->
            ( 1.1, [ thick [ ( 0.06, 0.99 ), ( 0.3, 0.01 ) ], thin [ ( 0.3, 0.01 ), ( 0.55, 0.9 ) ], thick [ ( 0.55, 0.9 ), ( 0.8, 0.01 ) ], thin [ ( 0.8, 0.01 ), ( 1.04, 0.99 ) ], serif 0.08 0.965, serif 0.55 0.965, serif 1.02 0.965 ] )

        '0' ->
            ( 0.64, oval ( 0.32, 0.5 ) 0.24 0.47 )

        '1' ->
            ( 0.42, [ thick [ ( 0.25, 0.04 ), ( 0.25, 0.98 ) ], mid [ ( 0.25, 0.96 ), ( 0.06, 0.79 ) ], thin [ ( 0.08, 0.035 ), ( 0.4, 0.035 ) ] ] )

        '2' ->
            ( 0.6, [ thin (bow ( 0.3, 0.73 ) 0.22 0.24 -90 20), thick (bow ( 0.3, 0.73 ) 0.22 0.24 15 125), mid [ ( 0.48, 0.59 ), ( 0.09, 0.1 ) ], mid [ ( 0.08, 0.07 ), ( 0.53, 0.07 ), ( 0.54, 0.19 ) ], mid [ ( 0.09, 0.73 ), ( 0.13, 0.65 ) ] ] )

        '3' ->
            ( 0.6, [ thin (bow ( 0.29, 0.74 ) 0.2 0.23 -70 30), thick (bow ( 0.29, 0.74 ) 0.2 0.23 25 140), thin [ ( 0.42, 0.56 ), ( 0.26, 0.52 ) ], thick (bow ( 0.29, 0.28 ) 0.23 0.25 30 150), thin (bow ( 0.29, 0.28 ) 0.23 0.25 150 265), thin (bow ( 0.29, 0.74 ) 0.2 0.23 -95 -70) ] )

        '4' ->
            ( 0.68, [ thick [ ( 0.45, 0.04 ), ( 0.45, 0.98 ) ], thin [ ( 0.45, 0.98 ), ( 0.04, 0.3 ), ( 0.65, 0.3 ) ], thin [ ( 0.3, 0.035 ), ( 0.6, 0.035 ) ] ] )

        '5' ->
            ( 0.6, [ thin [ ( 0.14, 0.94 ), ( 0.5, 0.94 ) ], mid [ ( 0.15, 0.95 ), ( 0.11, 0.55 ) ], thin (bow ( 0.28, 0.33 ) 0.25 0.3 -45 20), thick (bow ( 0.28, 0.33 ) 0.24 0.3 15 150), thin (bow ( 0.28, 0.33 ) 0.25 0.3 145 255) ] )

        '6' ->
            ( 0.62, [ thin (bow ( 0.4, 0.4 ) 0.32 0.58 45 -20), thick (bow ( 0.38, 0.42 ) 0.3 0.52 -20 -100) ] ++ oval ( 0.32, 0.31 ) 0.23 0.28 )

        '7' ->
            ( 0.6, [ mid [ ( 0.08, 0.93 ), ( 0.53, 0.93 ) ], thin [ ( 0.075, 0.97 ), ( 0.075, 0.74 ) ], thick [ ( 0.52, 0.94 ), ( 0.34, 0.5 ), ( 0.22, 0.01 ) ] ] )

        '8' ->
            ( 0.62, oval ( 0.31, 0.745 ) 0.2 0.22 ++ oval ( 0.31, 0.28 ) 0.24 0.25 )

        '9' ->
            let
                ( w, six ) =
                    glyph '6'
            in
            ( w, List.map (Tuple.mapSecond (List.map (\( x, y ) -> ( w - x, 1 - y )))) six )

        _ ->
            ( 0.35, [] )


spacing : Float
spacing =
    0.07


advances : String -> List ( Float, ( Float, List Stroke ) )
advances text =
    let
        step ch ( x, done ) =
            let
                ( w, strokes ) =
                    glyph ch
            in
            ( x + w + spacing, ( x + w / 2, ( w, strokes ) ) :: done )
    in
    String.foldl step ( 0, [] ) text |> Tuple.second |> List.reverse


length : String -> Float
length text =
    String.foldl (\ch sum -> sum + Tuple.first (glyph ch) + spacing) -spacing text


{-| Strokes of one glyph with its middle at `at` and its top toward `up`.
-}
drawn : { at : Point, up : Float, height : Float, stretch : Float, ink : Int } -> ( Float, List Stroke ) -> List Mark
drawn o ( w, strokes ) =
    let
        s =
            sin (degrees o.up)

        c =
            cos (degrees o.up)

        place ( x, y ) =
            let
                dx =
                    (x - w / 2) * o.height * o.stretch

                dy =
                    (y - 0.5) * o.height
            in
            ( Tuple.first o.at + dx * c + dy * s, Tuple.second o.at - dx * s + dy * c )
    in
    List.map (\( weight, points ) -> Line { points = List.map place points, width = weight * o.height, ink = o.ink }) strokes


{-| A straight word centred at a place, turned so that its top is toward `up`,
and stretched to `width` if one is given.
-}
word : { at : Point, up : Float, height : Float, width : Maybe Float, ink : Int } -> String -> List Mark
word o text =
    let
        total =
            length text

        stretch =
            case o.width of
                Just width ->
                    width / (total * o.height)

                Nothing ->
                    1

        one ( along, g ) =
            let
                d =
                    (along - total / 2) * o.height * stretch
            in
            drawn { at = Outline.polar o.at d (o.up + 90), up = o.up, height = o.height, stretch = stretch, ink = o.ink } g
    in
    List.concatMap one (advances text)


{-| A word along a circle, centred at a bearing. `radius` is to the middle of
the letters. Outward words run clockwise, inward ones the other way, so both
read from left to right.
-}
arc : { centre : Point, radius : Float, bearing : Float, height : Float, tops : Tops, ink : Int } -> String -> List Mark
arc o text =
    let
        total =
            length text

        ( turn, flip ) =
            case o.tops of
                Outward ->
                    ( 1, 0 )

                Inward ->
                    ( -1, 180 )

        one ( along, g ) =
            let
                b =
                    o.bearing + turn * (along - total / 2) * o.height / o.radius * 180 / pi
            in
            drawn { at = Outline.polar o.centre o.radius b, up = b + flip, height = o.height, stretch = 1, ink = o.ink } g
    in
    List.concatMap one (advances text)
