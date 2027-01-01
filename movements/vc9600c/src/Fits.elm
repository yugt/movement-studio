module Fits exposing (Fit, fits)

{-| Pairs of parts that may share volume at rest, each with its limit in mm³ and the reason
(a screw in its tapped hole, a pressed jewel). Everything else that overlaps fails the bake.
-}


type alias Fit =
    { a : String, b : String, volume : Float, reason : String }


fits : List Fit
fits =
    [ { a = "strike_hook", b = "strike_minute_piece", volume = 0.0005, reason = "the hook lies engaged in one of the 15 bases" }
    , { a = "astro.plate-module-screw-1", b = "plate-front-barrel", volume = 0.07, reason = "module plate screw cuts its thread in a base front bridge" }
    , { a = "astro.plate-module-screw-2", b = "plate-front-barrel", volume = 0.07, reason = "module plate screw cuts its thread in a base front bridge" }
    , { a = "astro.plate-module-screw-3", b = "plate-front-centre", volume = 0.07, reason = "module plate screw cuts its thread in a base front bridge" }
    , { a = "astro.plate-module-screw-4", b = "plate-front-centre", volume = 0.07, reason = "module plate screw cuts its thread in a base front bridge" }
    , { a = "astro.plate-module-screw-5", b = "plate-front-strike", volume = 0.07, reason = "module plate screw cuts its thread in a base front bridge" }
    , { a = "astro.plate-module-screw-6", b = "plate-front-strike", volume = 0.07, reason = "module plate screw cuts its thread in a base front bridge" }
    ]
