module Fits exposing (Fit, fits)

{-| Pairs of parts that may share volume at rest, each with its limit in mm³ and the reason
(a screw in its tapped hole, a pressed jewel). Everything else that overlaps fails the bake.
-}


type alias Fit =
    { a : String, b : String, volume : Float, reason : String }


fits : List Fit
fits =
    []
