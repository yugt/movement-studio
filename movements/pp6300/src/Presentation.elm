module Presentation exposing (view)

import Civil
import Html exposing (Html, aside, button, div, h1, p, span, text)
import Html.Attributes exposing (attribute, class, classList)
import Html.Events exposing (onClick)
import Html.Lazy exposing (lazy2)
import Profile
import Session exposing (Entry, Model, Msg(..), groupIds, running, selected)
import State exposing (Corrector(..), Crown(..), StrikeMode(..))
import Studio.Crown as Crown
import Studio.Disassembly as Guide
import Studio.Exploded as Exploded
import Studio.Format exposing (two)
import Studio.Layers as Layers
import Studio.Navigation as Navigation
import Studio.Shell as Shell
import Studio.Transport as Transport
import Studio.Ui as Ui exposing (btn, hints, spec)
import Watch.Disassembly as Plan


view : Model -> Shell.Screen Msg
view m =
    { select = Go
    , playing = running m
    , comparing = False
    , header =
        { masthead =
            Ui.masthead
                [ h1 [ attribute "aria-label" Profile.name ] [ span [ class "maker" ] [ text "PATEK PHILIPPE" ], span [ class "calibre" ] [ text "6300" ] ]
                , Ui.facts "Hand wind" { jewels = Profile.jewels, rate = Profile.rate }
                ]
        , sidebar = Sidebar
        , notes = Notes
        , manual = Nothing
        , repository = Just "https://github.com/yugt/movement-studio/tree/main/movements/pp6300"
        }
    , panel = panel m

    -- The long lists are rebuilt only when they change, not on every beat.
    , stage = lazy2 stage m.page m.parts
    , hud =
        [ Transport.status (Just Sync)
            Play
            (if not m.playing then
                Transport.Paused

             else
                Transport.Clock (m.live && m.speed == 1)
            )
        , div [ class "watch-time" ] [ text (clock m) ]
        ]
    , picker = text ""
    , tools =
        if m.page == Navigation.Exploded Exploded.Tray then
            text ""

        else
            Ui.orbitTools m.focus Focus Camera m.reverse Flip (Camera 0)
    , dock = dock m
    , extras =
        [ Transport.output m.sound
        , if m.notes then
            Ui.notes "PATEK PHILIPPE · 6300"
                Notes
                [ spec "Case / movement" "47.7 / 37 mm"
                , spec "Movement height" "10.7 mm"
                , spec "Modelled parts" (String.fromInt (List.length m.parts))
                , spec "Jewels, official / modelled" (String.fromInt Profile.jewels ++ " / " ++ String.fromInt Profile.modelledJewels)
                , p [ class "desc" ] [ text "A kinematic study. What each part's shape and place rest on is listed with the part; most hidden dimensions are estimates." ]
                ]

          else
            text ""
        ]
    }


stage : Navigation.Page -> List Entry -> Html Msg
stage page parts =
    Shell.packedStage page parts Over Inspect


partList : List Entry -> String -> Html Msg
partList parts group =
    div [ class "part-list" ]
        (List.filter (\part -> part.group == group) parts
            |> List.map (\part -> btn "" (Inspect part.number) part.name [ span [] [ text part.name ], span [ class "class" ] [ text part.evidence.class ] ])
        )


clock : Model -> String
clock m =
    let
        d =
            State.date m.watch

        t =
            floor (State.secondsOfDay m.watch)
    in
    String.fromInt d.year
        ++ "-"
        ++ two d.month
        ++ "-"
        ++ two d.day
        ++ " "
        ++ two (t // 3600)
        ++ ":"
        ++ two (modBy 60 (t // 60))
        ++ ":"
        ++ two (modBy 60 t)


icon : String -> String
icon group =
    case group of
        "Case" ->
            "Watch"

        "Time dial" ->
            "Disc3"

        "Calendar dial" ->
            "CircleDot"

        "Year" ->
            "CalendarDays"

        "Calendar" ->
            "CalendarDays"

        "Frame" ->
            "Layers"

        "Strike" ->
            "Orbit"

        "Keyless" ->
            "SlidersHorizontal"

        _ ->
            "Cog"


controls : Model -> Html Msg
controls m =
    let
        row title items =
            div [] [ div [ class "caption" ] [ text title ], div [ class "segmented" ] items ]

        choice chosen label msg =
            button [ classList [ ( "chosen", chosen ) ], Ui.pressed chosen, onClick msg ] [ text label ]

        mode value label =
            choice (m.watch.mode == value) label (Mode value)

        crown value label =
            choice (m.watch.crown == value) label (SetCrown value)

        percent k =
            String.fromInt (round (100 * k)) ++ " %"

        -- What turning the crown does in each of its positions.
        turning =
            case m.watch.crown of
                Winding ->
                    row ("WIND · movement " ++ percent m.watch.reserve.going ++ " · strike " ++ percent m.watch.reserve.strike)
                        [ btn "" (Wind -3) "Turn the crown counterclockwise: winds the strikework" [ text "↺ strike" ]
                        , btn "" (Wind 3) "Turn the crown clockwise: winds the movement" [ text "↻ movement" ]
                        ]

                -- The alarm's own row below sets it a quarter at a time.
                AlarmSetting ->
                    text ""

                HandSetting ->
                    row "SET THE TIME" (Crown.adjust Adjust [ -60, -1, 1, 60 ])

        correct which label =
            btn "" (Correct which) ("Corrector: " ++ label) [ text label ]
    in
    div [ class "watch-controls" ]
        [ row "STRIKE" [ mode Silent "Silence", mode Grande "Grande", mode Petite "Petite" ]
        , row "REPEATER" [ btn "" Repeat "Press the repeater pusher in the crown" [ text "Strike the time" ] ]
        , row ("ALARM " ++ two (m.watch.alarm.minutes // 60) ++ ":" ++ two (modBy 60 m.watch.alarm.minutes))
            [ btn "" (AlarmSet -1) "Alarm a quarter hour earlier" [ text "−" ]
            , btn "" (AlarmSet 1) "Alarm a quarter hour later" [ text "+" ]
            , choice m.watch.alarm.armed
                (if m.watch.alarm.armed then
                    "On"

                 else
                    "Off"
                )
                AlarmSwitch
            ]
        , row "DATE REPEATER" [ btn "" SoundDate "Press the date pusher" [ text "Strike the date" ] ]
        , row "CROWN" [ crown Winding "R", crown AlarmSetting "A", crown HandSetting "H" ]
        , turning
        , row ("SECOND ZONE +" ++ String.fromInt m.watch.zoneHours ++ " h") [ btn "" (Zone -1) "Second zone back an hour" [ text "−" ], btn "" (Zone 1) "Second zone on an hour" [ text "+" ] ]
        , row "CORRECTORS" [ correct DayCorrector "Day", correct DateCorrector "Date", correct MonthCorrector "Month", correct MoonCorrector "Moon", correct YearBack "Year −", correct YearForward "Year +" ]
        , row "ADVANCE" [ btn "" (Jump 3600) "Advance an hour" [ text "1 h" ], btn "" (Jump 86400) "Advance a day" [ text "1 day" ], btn "" (Jump (28 * 86400)) "Advance four weeks" [ text "4 weeks" ] ]
        ]


evidence : Entry -> Html Msg
evidence part =
    div [ class "evidence" ]
        [ spec "Group" part.group
        , spec "Evidence" part.evidence.class
        , if part.evidence.source == "" then
            text ""

          else
            spec "Source" part.evidence.source
        , p [ class "desc" ] [ text part.evidence.note ]
        ]


panel : Model -> Html Msg
panel m =
    case m.page of
        Navigation.Exploded section ->
            let
                current =
                    selected m
            in
            Exploded.panel
                { modes = { active = section, stack = Section Exploded.Stack, tray = Section Exploded.Tray, sequence = Section Exploded.Sequence }
                , steps = m.steps
                , current = Just current.first.number
                , reference = numbers
                , inspect = Inspect
                , metal = m.metal
                , finish = Finish
                }
                (Exploded.study current.name current.first.group)
                (div [ class "details" ] (List.map evidence (Plan.members current |> List.take 1)))

        _ ->
            let
                groups =
                    List.map (\g -> { id = g, name = g, icon = icon g }) (groupIds m)

                members group =
                    List.filter (\part -> part.group == group) m.parts
            in
            Layers.panel
                { dial = m.page == Navigation.Dial
                , parts = groups
                , state = m.layers
                , select = Select
                , hide = Hide
                , isolate = Isolate
                , isolated = Layers.isolated (groupIds m) m.layers
                , opens = \_ -> False
                , more = \_ -> text ""
                , description = \g -> String.fromInt (List.length (members g.id)) ++ " parts"
                , content = \g -> lazy2 partList m.parts g.id
                , caption = "Controls"
                , crown = controls m
                }


numbers : Plan.Step Entry -> String
numbers step =
    case step.rest of
        [] ->
            two step.first.number

        _ ->
            two step.first.number ++ "–" ++ two (step.first.number + List.length step.rest)


dock : Model -> List (Html Msg)
dock m =
    let
        transport =
            Transport.view
                { playing = m.playing
                , play = Play
                , step = Beat
                , speed = m.speed
                , setSpeed = Speed
                , sound = m.sound.enabled
                , toggleSound = ToggleSound
                , restart = Nothing
                }
                (Transport.Movement Profile.rate (State.secondsOfDay m.watch * 7))

        switch section =
            Exploded.switch { active = section, stack = Section Exploded.Stack, tray = Section Exploded.Tray, sequence = Section Exploded.Sequence }
    in
    case m.page of
        Navigation.Exploded Exploded.Sequence ->
            [ div [ class "paired" ] (Guide.controls m.steps (selected m) (numbers (selected m)) Nothing (\target -> Inspect target.first.number) ++ [ switch Exploded.Sequence ]), hints "Drag to rotate" ]

        Navigation.Exploded Exploded.Stack ->
            [ div [ class "paired" ] [ Exploded.separation m.spread Spread, transport, switch Exploded.Stack ], hints "Drag to rotate" ]

        Navigation.Exploded Exploded.Tray ->
            [ div [ class "paired" ] [ switch Exploded.Tray ], Exploded.hint m.hover m.parts ]

        _ ->
            [ transport, hints "Drag to rotate" ]
