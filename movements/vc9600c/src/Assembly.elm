module Assembly exposing (Part, parts)

import Cad.Solid exposing (Solid(..))


type alias Part =
    { id : String, name : String, solid : Solid, level : Int, color : Int }


disc z height radius bore =
    Cylinder { x = 0, y = 0, zMin = z, height = height, radius = radius, bore = bore }


holes count distance radius =
    List.range 1 count
        |> List.map
            (\i ->
                let
                    a =
                        2 * pi * toFloat i / toFloat count
                in
                Cylinder { x = distance * cos a, y = distance * sin a, zMin = -1, height = 5, radius = radius, bore = 0 }
            )



-- Removal order is independent of the exploded stack levels.


parts : List Part
parts =
    [ Part "arbor"
        "Arbor"
        (Revolve { x = 0, y = 0, z = 0, profile = [ ( 0, 0 ), ( 0.52, 0 ), ( 0.52, 2.4 ), ( 0.95, 2.4 ), ( 0.95, 2.73 ), ( 0.83, 2.85 ), ( 0, 2.85 ) ] })
        3
        0x009DAEC4
    , Part "wheel" "Wheel blank" (Cut (disc 1.6 0.55 8.5 0.61) (holes 6 5.2 2.16)) 2 0x00E0B15A
    , Part "bearing" "Bearing jewel" (disc 0.1 0.95 1.85 0.6) 1 0x00BD315A
    , Part "plate" "Main plate" (Cut (disc 0 1 12 1.9) (holes 3 10.3 0.65)) 0 0x00C1C6CA
    ]
