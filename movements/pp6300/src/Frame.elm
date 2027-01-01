module Frame exposing (fits, parts, pose, studies)

{-| Main plate, bridges, cocks, screws and jewels. So far: the plate blank with
the seats of the slice, and its jewels.
-}

import Cad.Solid exposing (Solid(..))
import Calendar
import Kit exposing (span)
import Layout exposing (Arbor)
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)
import Strike


plateZ : Layout.Span
plateZ =
    span 7.3 8.1


{-| Jewels sit flush with the calendar face of the plate.
-}
seat : Layout.Span
seat =
    span plateZ.low (plateZ.low + 0.4)


at : Arbor -> ( Float, Float )
at a =
    ( a.x, a.y )


plate : Solid
plate =
    let
        hole z radius a =
            Kit.disc (at a) z radius

        through =
            span (plateZ.low - 0.1) (plateZ.high + 0.1)

        -- Open to the time face, for a wheel that runs in the plate.
        recess =
            span 7.75 (plateZ.high + 0.1)

        jewelHole a =
            [ hole (span (plateZ.low - 0.1) seat.high) 0.7 a, hole through 0.35 a ]
    in
    Cut (Kit.disc ( 0, 0 ) plateZ Layout.plateRadius)
        ([ hole recess 3.2 Layout.intermediate
         , hole recess 2.15 Layout.centre
         , hole through 1.65 Layout.intermediate
         , hole through 0.8 Layout.goingBarrel
         , hole (span 7.5 (plateZ.high + 0.1)) Layout.minute.staff Layout.minute
         , hole (span (plateZ.low - 0.1) seat.high) 1.0 Layout.centre
         , hole through 0.55 Layout.centre
         ]
            ++ Calendar.seats
            ++ List.concatMap jewelHole [ Layout.third, Layout.fourth, Layout.escape ]
            ++ Strike.seats
        )


jewel : String -> Arbor -> { radius : Float, hole : Float } -> Part
jewel id a size =
    Part.new { id = id, name = "Jewel, " ++ a.id, finish = Ruby, evidence = Part.inferred "size" }
        (Kit.jewel { radius = size.radius, hole = size.hole, z = span 0 (seat.high - seat.low) })
        |> Part.at (Pose.move a.x a.y seat.low)
        |> Part.on a.id


parts : List Part
parts =
    [ jewel "jewel-centre" Layout.centre { radius = 1.0, hole = Layout.centre.staff }
    , jewel "jewel-third" Layout.third { radius = 0.7, hole = 0.15 }
    , jewel "jewel-fourth" Layout.fourth { radius = 0.7, hole = 0.15 }
    , jewel "jewel-escape" Layout.escape { radius = 0.7, hole = 0.15 }
    , Part.new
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
