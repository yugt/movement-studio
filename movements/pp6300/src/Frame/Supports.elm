module Frame.Supports exposing (bearings)

{-| Where one moving part carries another that moves otherwise: a pawl on its
pin, a wheel loose on a tube, a spring in its bore. The support check takes
each only if the two really touch, and reports one that does not.
-}


type alias Bearing =
    { part : String, on : String, reason : String }


bearings : List Bearing
bearings =
    pawls ++ loose ++ hairspring ++ lugs


pawls : List Bearing
pawls =
    List.map (\( part, on ) -> Bearing part on "pawl on its pin")
        [ ( "calendar-day-pawl", "calendar-rocker" )
        , ( "calendar-date-pawl", "calendar-grand-lever" )
        , ( "calendar-month-pawl", "calendar-month-lever" )
        , ( "calendar-moon-pawl", "calendar-moon-lever" )
        , ( "calendar-day-corrector-pawl", "calendar-day-corrector" )
        , ( "calendar-date-corrector-pawl", "calendar-date-corrector" )
        , ( "calendar-month-corrector-pawl", "calendar-month-corrector" )
        , ( "calendar-moon-corrector-pawl", "calendar-moon-corrector" )
        , ( "year-click", "year-click-lever" )
        , ( "year-forward-corrector-pawl", "year-forward-corrector" )
        , ( "year-back-corrector-pawl", "year-back-corrector" )
        , ( "strike-trigger-pawl", "strike-trigger-rocker" )
        , ( "strike-manual-pawl", "strike-manual-rocker" )
        ]


loose : List Bearing
loose =
    [ Bearing "keyless-strike-ratchet" "strike-sun-2" "winding ratchet loose on the date output's sleeve"
    , Bearing "calendar-date-arbor" "year-star" "arbor turning inside the year star's tube"
    , Bearing "calendar-minute-arbor" "calendar-hour-tube" "arbor turning inside the 24-hour tube"
    , Bearing "calendar-date-shaft" "calendar-moon-disc" "shaft turning inside the moon's tube"
    , Bearing "year-four-year" "calendar-month-star" "pinion loose on the month arbor"
    , Bearing "calendar-link" "calendar-rocker" "link on the rocker's pin"
    , Bearing "calendar-link-pin" "calendar-link" "pin through the link and the grand lever's tail"
    , Bearing "hour-wheel" "cannon-pinion" "hour wheel loose on the cannon pinion"
    , Bearing "zone-tube" "hour-wheel" "second-zone tube on the hour wheel, set by its jumper"
    , Bearing "zone-jumper" "hour-wheel" "jumper pivoted on the hour wheel"
    , Bearing "zone-jumper-spring" "hour-wheel" "spring carried by the hour wheel"
    , Bearing "zone-plus-finger" "zone-plus-lever" "finger on its lever's pin"
    , Bearing "zone-minus-finger" "zone-minus-lever" "finger on its lever's pin"
    , Bearing "alarm-carrier" "alarm-arbor" "carrier wheel loose on the alarm arbor"
    , Bearing "alarm-output" "alarm-arbor" "output sun loose on the alarm arbor"
    , Bearing "alarm-planet" "alarm-carrier" "planet on the carrier's pin"
    , Bearing "strike-minute-snail" "cannon-pinion" "snails' tube on the cannon pinion"
    , Bearing "strike-hour-piece" "strike-arbor" "piece loose on the strike arbor"
    , Bearing "strike-quarter-piece" "strike-hour-piece" "piece loose on the hour piece's tube"
    , Bearing "strike-minute-piece" "strike-quarter-piece" "piece loose on the quarter piece's tube"
    , Bearing "strike-surprise" "strike-minute-snail" "surprise piece on the minute snail's pin"
    , Bearing "strike-governor-weight-a" "strike-governor-carrier" "weight on its pin of the governor"
    , Bearing "strike-governor-weight-b" "strike-governor-carrier" "weight on its pin of the governor"
    , Bearing "strike-governor-spring-a" "strike-governor-carrier" "spring carried by the governor"
    , Bearing "strike-governor-spring-b" "strike-governor-carrier" "spring carried by the governor"
    ]


{-| One spring, split where it bends.
-}
hairspring : List Bearing
hairspring =
    let
        turn i =
            "hairspring-" ++ String.padLeft 2 '0' (String.fromInt i)
    in
    Bearing (turn 1) "balance-collet" "inner end in the collet"
        :: List.map (\i -> Bearing (turn (i + 1)) (turn i) "one spring, split where it bends") (List.range 1 7)


lugs : List Bearing
lugs =
    List.concatMap
        (\lug ->
            List.concatMap
                (\side ->
                    [ Bearing (lug ++ "spring-" ++ side ++ "-2") (lug ++ "yoke") "middle turn lying in the yoke's bore" ]
                )
                [ "left", "right" ]
                ++ [ Bearing (lug ++ "spreader") (lug ++ "yoke") "spreader sliding in the yoke" ]
        )
        [ "lug-12-", "lug-6-" ]
