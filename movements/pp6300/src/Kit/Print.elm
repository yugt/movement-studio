module Kit.Print exposing (Face(..), Mark(..), Print, arcOfTicks, encode, mirrored, numerals, ticks)

{-| Dial and disc print. Marks are flat ink on a face of a part, drawn by the
renderer from these outlines, so they stay sharp and add no solids. Positions
are millimetres in the part's own x and y, as seen from the time side, on both
faces; letters read correctly from the side that is printed, and `turn` is
counter-clockwise as that reader sees it.

A calendar-face layout is written as seen from the calendar side and passed
through `mirrored`.

-}

import Json.Encode as E


type Face
    = TimeFace
    | CalendarFace


type Mark
    = Text { at : ( Float, Float ), size : Float, turn : Float, ink : Int, text : String }
    | Line { points : List ( Float, Float ), width : Float, ink : Int }
    | Arc { at : ( Float, Float ), radius : Float, from : Float, to : Float, width : Float, ink : Int }
    | Fill { points : List ( Float, Float ), ink : Int }


type alias Print =
    { face : Face, marks : List Mark }


{-| Turn a layout written as seen from the calendar side into model x.
-}
mirrored : List Mark -> Print
mirrored marks =
    let
        flip ( x, y ) =
            ( -x, y )

        mark m =
            case m of
                Text t ->
                    Text { t | at = flip t.at }

                Line l ->
                    Line { l | points = List.map flip l.points }

                Arc a ->
                    Arc { a | at = flip a.at, from = pi - a.to, to = pi - a.from }

                Fill f ->
                    Fill { f | points = List.map flip f.points }
    in
    Print CalendarFace (List.map mark marks)


{-| Radial strokes, `count` to the full circle, the first at 12 o'clock.
-}
ticks : { at : ( Float, Float ), inner : Float, outer : Float, count : Int, width : Float, ink : Int } -> List Mark
ticks o =
    arcOfTicks { at = o.at, inner = o.inner, outer = o.outer, width = o.width, ink = o.ink } <|
        List.map (\i -> pi / 2 - 2 * pi * toFloat i / toFloat o.count) (List.range 0 (o.count - 1))


arcOfTicks : { at : ( Float, Float ), inner : Float, outer : Float, width : Float, ink : Int } -> List Float -> List Mark
arcOfTicks o angles =
    let
        ( x, y ) =
            o.at

        point r a =
            ( x + r * cos a, y + r * sin a )
    in
    List.map (\a -> Line { points = [ point o.inner a, point o.outer a ], width = o.width, ink = o.ink }) angles


{-| Upright labels spaced round a circle, clockwise from 12 o'clock.
-}
numerals : { at : ( Float, Float ), radius : Float, size : Float, ink : Int } -> List String -> List Mark
numerals o labels =
    let
        ( x, y ) =
            o.at

        label i text =
            let
                a =
                    pi / 2 - 2 * pi * toFloat i / toFloat (List.length labels)
            in
            Text { at = ( x + o.radius * cos a, y + o.radius * sin a ), size = o.size, turn = 0, ink = o.ink, text = text }
    in
    List.indexedMap label labels


encode : Print -> E.Value
encode p =
    let
        point ( x, y ) =
            E.list E.float [ x, y ]

        mark m =
            case m of
                Text t ->
                    E.object [ ( "kind", E.string "text" ), ( "at", point t.at ), ( "size", E.float t.size ), ( "turn", E.float t.turn ), ( "ink", E.int t.ink ), ( "text", E.string t.text ) ]

                Line l ->
                    E.object [ ( "kind", E.string "line" ), ( "points", E.list point l.points ), ( "width", E.float l.width ), ( "ink", E.int l.ink ) ]

                Arc a ->
                    E.object [ ( "kind", E.string "arc" ), ( "at", point a.at ), ( "radius", E.float a.radius ), ( "from", E.float a.from ), ( "to", E.float a.to ), ( "width", E.float a.width ), ( "ink", E.int a.ink ) ]

                Fill f ->
                    E.object [ ( "kind", E.string "fill" ), ( "points", E.list point f.points ), ( "ink", E.int f.ink ) ]
    in
    E.object
        [ ( "face"
          , E.string
                (if p.face == TimeFace then
                    "time"

                 else
                    "calendar"
                )
          )
        , ( "marks", E.list mark p.marks )
        ]
