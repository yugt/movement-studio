module Exterior.Scales exposing
    ( Label
    , alarm24
    , crownPosition
    , date
    , hour24
    , month
    , nearest
    , strikeMode
    , weekday
    )

{-| What is printed round each scale and at what bearing, shared by the print
and by the tests that read the hands against it. `""` is a dot.
-}


type alias Label =
    { text : String, bearing : Float }


around : Float -> List String -> List Label
around from texts =
    List.indexedMap (\i t -> Label t (from + toFloat i * 360 / toFloat (List.length texts))) texts


{-| 24 at the top, even hours.
-}
alarm24 : List Label
alarm24 =
    around 0
        (List.map
            (\i ->
                String.fromInt
                    (if i == 0 then
                        24

                     else
                        2 * i
                    )
            )
            (List.range 0 11)
        )


{-| 24 at the bottom, with a dot at each odd hour.
-}
hour24 : List Label
hour24 =
    around 180
        (List.map
            (\h ->
                if h == 0 then
                    "24"

                else if modBy 2 h == 0 then
                    String.fromInt h

                else
                    ""
            )
            (List.range 0 23)
        )


{-| 31 places, 31 at the top: odd numbers printed, dots at the even ones.
-}
date : List Label
date =
    around (360 / 31)
        (List.map
            (\d ->
                if modBy 2 d == 1 then
                    String.fromInt d

                else
                    ""
            )
            (List.range 1 31)
        )


weekday : List Label
weekday =
    around 0 [ "LUN", "MAR", "MER", "JEU", "VEN", "SAM", "DIM" ]
        |> List.concatMap (\l -> [ l, Label "" (l.bearing + 180 / 7) ])


month : List Label
month =
    around 0 [ "JAN", "", "MAR", "", "MAI", "", "JUI", "", "SEP", "", "NOV", "" ]


strikeMode : List Label
strikeMode =
    [ Label "S" 244, Label "G" 223, Label "P" 205 ]


crownPosition : List Label
crownPosition =
    [ Label "R" 157, Label "A" 136, Label "H" 117 ]


{-| The text at the place nearest a bearing: the hand's reading.
-}
nearest : List Label -> Float -> String
nearest labels bearing =
    let
        off l =
            let
                d =
                    l.bearing - bearing
            in
            abs (d - 360 * toFloat (round (d / 360)))
    in
    List.sortBy off labels |> List.head |> Maybe.map .text |> Maybe.withDefault ""
