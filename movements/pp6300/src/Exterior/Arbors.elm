module Exterior.Arbors exposing (alarmDial, crownPosition, goingReserve, strikeMode, strikeReserve, timeDate)

{-| The dial arbors that `Layout` lists but does not name, looked up by id.
-}

import Layout exposing (Arbor)


find : String -> Arbor
find id =
    List.filter (\a -> a.id == id) Layout.arbors
        |> List.head
        -- The tests fail if an id is gone; the centre is only there to type.
        |> Maybe.withDefault Layout.centre


alarmDial : Arbor
alarmDial =
    find "alarm-dial"


timeDate : Arbor
timeDate =
    find "time-date"


goingReserve : Arbor
goingReserve =
    find "going-reserve"


strikeReserve : Arbor
strikeReserve =
    find "strike-reserve"


strikeMode : Arbor
strikeMode =
    find "strike-mode"


crownPosition : Arbor
crownPosition =
    find "crown-position"
