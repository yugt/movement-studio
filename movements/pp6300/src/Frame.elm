module Frame exposing (fits, parts, pose, studies)

{-| The main plate: a blank with the openings each module asks for in its
`seats`. Bridges, cocks and jewels stay with the module whose arbors they carry.
-}

import Cad.Solid exposing (Solid(..))
import Calendar
import Going
import Keyless
import Kit exposing (span)
import Layout
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)
import Strike


plateZ : Layout.Span
plateZ =
    span 7.3 8.1


plate : Solid
plate =
    Cut (Kit.disc ( 0, 0 ) plateZ Layout.plateRadius)
        (Going.seats ++ Strike.seats ++ Calendar.seats ++ Keyless.seats)


parts : List Part
parts =
    [ Part.new
        { id = "main-plate"
        , name = "Main plate"
        , finish = Nickel
        , evidence = Part.evidence Part.Official "M63" "37 mm overall and 10.7 mm high; plate thickness and seats are ours"
        }
        plate
    ]


pose : State -> List ( String, Pose )
pose _ =
    []


fits : List Fit
fits =
    []


studies : List Study
studies =
    []
