module Layout exposing (..)

{-| Numbers used by more than one module, in millimetres. Provisional until measured; see docs/DESIGN.md.
-}


type alias Axis =
    ( Float, Float )


caseRadius : Float
caseRadius =
    22.5


caseHeight : Float
caseHeight =
    14.99


movementRadius : Float
movementRadius =
    18


movementHeight : Float
movementHeight =
    10.96


{-| Back face of the astronomical module; its front is `movementHeight`.
-}
moduleBack : Float
moduleBack =
    8.16



-- Front subdials, as (x, y) from the civil dial


calendarAxis : Axis
calendarAxis =
    ( 0, 10.37 )


zoneAxis : Axis
zoneAxis =
    ( 8.78, 0 )


sunAxis : Axis
sunAxis =
    ( 0, -10.12 )


moonAxis : Axis
moonAxis =
    ( -8.86, 0 )
