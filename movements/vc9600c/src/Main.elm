port module Main exposing (main)

import Assembly
import Base.Strike
import Browser.Events
import Drive
import Html exposing (Html, button, div, h1, input, text)
import Html.Attributes exposing (attribute, class, value)
import Html.Events exposing (onClick, onInput)
import Layout
import Model exposing (State)
import Profile
import Studio.Disassembly as Guide
import Studio.Exploded as Exploded
import Studio.Format exposing (two)
import Studio.Layers as Layers
import Studio.Navigation as Navigation
import Studio.Shell as Shell
import Studio.Ui as Ui
import Task
import Time
import Watch.Disassembly as Plan


port render : { mode : String, dial : Bool, spread : Int, metal : Bool, visible : List String, selected : List String, layer : String, moving : List String, rolling : List String, stemZ : Float } -> Cmd msg


port animate : { poses : List Float, rolls : List Float, flexed : Assembly.Flexed } -> Cmd msg


port chime : List { time : Float, hammer : Int } -> Cmd msg


port strikeStarted : (Int -> msg) -> Sub msg


port sound : Bool -> Cmd msg


port camera : Float -> Cmd msg


port orbit : ({ x : Float, y : Float } -> msg) -> Sub msg


port picked : (Int -> msg) -> Sub msg


type alias Entry =
    { number : Int, id : String, name : String, group : String, level : Int, evidence : String, source : String }


type alias Flags =
    { parts : List Entry, tab : String, showcase : Bool }


type alias Step =
    Plan.Step Entry


type Mode
    = Face Bool
    | Stack
    | Tray
    | Sequence Step


{-| `flipped` in the renderer is the back of this watch: +z, the front, faces an unturned camera.
-}
type alias Model =
    { parts : List Entry
    , showcase : Bool
    , steps : List Step
    , mode : Mode
    , layers : Layers.State
    , watch : State
    , playing : Bool
    , speed : Float
    , strikeStart : Maybe Time.Posix
    , lastFrame : Maybe Time.Posix
    , soundOn : Bool
    , sidebar : Bool
    , focus : Bool
    , notes : Bool
    , spread : Int
    , metal : Bool
    , hover : Int
    , reverse : Bool
    }


type Msg
    = Go Mode
    | Restore Navigation.Page
    | Select String
    | Toggle String
    | Inspect Int
    | Orbit { x : Float, y : Float }
    | Hover Int
    | Spread Int
    | Finish Bool
    | Camera Float
    | Flip
    | Sidebar
    | Focus
    | Notes
    | Escape
    | StrikeStarted Int
    | Tick Time.Posix
    | Play
    | Speed Float
    | AskNow
    | Now Time.Posix
    | Date String
    | Work (State -> State)
    | Strike
    | HoursOnly Bool
    | Sound


{-| The layer that shows and hides a part: the strap goes with the case that holds it.
-}
layer : Entry -> String
layer part =
    if part.group == "Strap" then
        "Exterior.Case"

    else
        part.group


groups : List Entry -> List String
groups =
    List.foldl
        (\p found ->
            if List.member (layer p) found then
                found

            else
                found ++ [ layer p ]
        )
        []


{-| Part groups are named by the module authors; a module's own name is put in words here.
-}
layerName : String -> String
layerName group =
    case group of
        "Exterior.Case" ->
            "Case"

        "Exterior.Back" ->
            "Star face"

        "Base.Going" ->
            "Going train"

        "Base.Chrono" ->
            "Chronograph"

        "Base.Strike" ->
            "Repeater"

        "Base.Stars" ->
            "Sidereal and reserve"

        "Base.Tourbillon" ->
            "Tourbillon"

        "Base.Plates" ->
            "Plates and bridges"

        "Astro.Civil" ->
            "Civil time works"

        "Astro.Calendar" ->
            "Perpetual calendar"

        "Astro.Sun" ->
            "Sun works"

        "Astro.Plates" ->
            "Module plates"

        _ ->
            group


page : Mode -> Navigation.Page
page mode =
    case mode of
        Face back ->
            Navigation.face (not back)

        Stack ->
            Navigation.Exploded Exploded.Stack

        Tray ->
            Navigation.Exploded Exploded.Tray

        Sequence _ ->
            Navigation.Exploded Exploded.Sequence


modeFor : List Step -> Navigation.Page -> Mode
modeFor steps destination =
    case destination of
        Navigation.Back ->
            Face True

        Navigation.Exploded Exploded.Sequence ->
            Plan.at 1 steps |> Maybe.map Sequence |> Maybe.withDefault Stack

        Navigation.Exploded Exploded.Tray ->
            Tray

        Navigation.Exploded Exploded.Stack ->
            Stack

        _ ->
            Face False


send : Model -> ( Model, Cmd Msg )
send m =
    let
        ( mode, visible, selected ) =
            case m.mode of
                Sequence step ->
                    ( "sequence", Plan.remaining step m.steps, Plan.members step )

                Stack ->
                    ( "stack", m.parts, [] )

                Tray ->
                    ( "tray", m.parts, [] )

                Face _ ->
                    ( "face", List.filter (\p -> not (Layers.isHidden (layer p) m.layers)) m.parts, [] )
    in
    ( m
    , render
        { mode = mode
        , dial = (m.mode == Face True) /= m.reverse
        , spread = m.spread
        , metal = m.metal
        , visible = List.map .id visible
        , selected = List.map .id selected
        , layer = m.layers.selection
        , moving = Assembly.moving
        , rolling = Assembly.rolling
        , stemZ = Layout.stemZ
        }
    )


move : Model -> ( Model, Cmd Msg )
move m =
    ( m, animate { poses = Assembly.poses m.watch, rolls = Assembly.rolls m.watch, flexed = Assembly.flexed m.watch } )


update : Msg -> Model -> ( Model, Cmd Msg )
update msg m =
    case msg of
        Go mode ->
            send { m | mode = mode, layers = Layers.navigate (page m.mode) (page mode) m.layers, sidebar = False, notes = False, hover = 0, reverse = False }
                |> Tuple.mapSecond (\cmd -> Cmd.batch [ cmd, camera 0 ])

        Restore destination ->
            update (Go (modeFor m.steps destination)) m

        Select key ->
            send { m | layers = Layers.select (groups m.parts) key m.layers, sidebar = False }

        Toggle key ->
            send { m | layers = Layers.toggle key m.layers }

        Orbit angles ->
            case m.mode of
                Face back ->
                    let
                        side =
                            Navigation.dialSide back angles
                    in
                    if side == back then
                        ( m, Cmd.none )

                    else
                        -- Keep the camera basis fixed during the drag.
                        ( { m | mode = Face side, reverse = not m.reverse }, Cmd.none )

                _ ->
                    ( m, Cmd.none )

        Inspect n ->
            case Plan.find n m.steps of
                Just step ->
                    update (Go (Sequence step)) m

                Nothing ->
                    ( m, Cmd.none )

        Hover n ->
            ( { m | hover = n }, Cmd.none )

        Spread n ->
            send { m | spread = n }

        Finish metal ->
            send { m | metal = metal }

        Camera scale ->
            if scale == 0 then
                send { m | reverse = False } |> Tuple.mapSecond (\cmd -> Cmd.batch [ cmd, camera 0 ])

            else
                ( m, camera scale )

        Flip ->
            case m.mode of
                Face back ->
                    update (Go (Face (not back))) m

                _ ->
                    send { m | reverse = not m.reverse }

        Sidebar ->
            ( Shell.sidebar m, Cmd.none )

        Focus ->
            ( Shell.focus m, Cmd.none )

        Notes ->
            ( { m | notes = not m.notes }, Cmd.none )

        Escape ->
            ( { m | sidebar = False, focus = False, notes = False }, Cmd.none )

        StrikeStarted ms ->
            ( { m | strikeStart = Just (Time.millisToPosix ms) }, Cmd.none )

        Tick now ->
            let
                dt =
                    Shell.deltaMs m.lastFrame now / 1000

                speed =
                    if m.playing then
                        m.speed

                    else
                        0
            in
            move { m | watch = Drive.advanceFrame m.strikeStart now dt speed m.watch, lastFrame = Just now }

        Play ->
            ( { m | playing = not m.playing }, Cmd.none )

        Speed speed ->
            ( { m | speed = speed, playing = True }, Cmd.none )

        AskNow ->
            ( m, Task.perform Now Time.now )

        Now now ->
            setTime (Drive.fromPosix now) m

        Date entered ->
            case Drive.parseDate entered of
                Just civil ->
                    setTime civil m

                Nothing ->
                    ( m, Cmd.none )

        Work change ->
            move { m | watch = change m.watch }

        Strike ->
            let
                watch =
                    Drive.struck m.watch

                blows =
                    case ( m.watch.strike, watch.strike ) of
                        ( Nothing, Just strike ) ->
                            List.map (\{ time, hammer } -> { time = time, hammer = hammer }) (Base.Strike.blows strike)

                        _ ->
                            []
            in
            if List.isEmpty blows then
                ( m, Cmd.none )

            else
                move { m | watch = watch, strikeStart = Nothing }
                    |> Tuple.mapSecond (\cmd -> Cmd.batch [ cmd, chime blows ])

        HoursOnly on ->
            let
                watch =
                    m.watch
            in
            move { m | watch = { watch | hoursOnly = on } }

        Sound ->
            ( { m | soundOn = not m.soundOn }, sound (not m.soundOn) )


setTime : Float -> Model -> ( Model, Cmd Msg )
setTime civil m =
    let
        watch =
            m.watch
    in
    move { m | watch = { watch | civil = civil } }


shortcut : Model -> Shell.Shortcut -> Maybe Msg
shortcut m key =
    case ( key, m.mode ) of
        ( Shell.Escape, _ ) ->
            Just Escape

        ( Shell.Move by, Sequence step ) ->
            if m.notes then
                Nothing

            else
                Plan.at (step.ordinal + by) m.steps |> Maybe.map (Sequence >> Go)

        _ ->
            Nothing


{-| What is known of a part: its evidence class and where it comes from.
-}
facts : Entry -> List (Html msg)
facts part =
    [ Html.strong [] [ text part.name ]
    , Ui.spec "Layer" (layerName part.group)
    , Ui.spec "Evidence" part.evidence
    , Html.p [] [ text part.source ]
    ]


showcaseBar : Model -> Html Msg
showcaseBar m =
    let
        audio glyph label action enabled =
            button [ class "tool", onClick action, attribute "aria-label" label, Html.Attributes.title label, attribute "data-sound" "", Ui.pressed enabled ] [ Ui.icon glyph ]

        playback =
            if m.playing then
                "Pause"

            else
                "Play"
    in
    div [ class "showcase-bar", attribute "role" "group", attribute "aria-label" "Watch controls" ]
        [ Html.a [ class "tool", Html.Attributes.href "../", Html.Attributes.title "All movements", attribute "aria-label" "All movements" ] [ Ui.icon "ArrowLeft" ]
        , Ui.toggleTool "Watch" "Front" (m.mode == Face False) (Go (Face False))
        , Ui.toggleTool "Orbit" "Back" (m.mode == Face True) (Go (Face True))
        , Ui.tool playback playback Play
        , audio "Clock3" "Strike the time" Strike (m.watch.strike /= Nothing)
        , audio
            (if m.soundOn then
                "Volume2"

             else
                "VolumeX"
            )
            "Sound"
            Sound
            m.soundOn
        , Html.a
            [ class "tool"
            , Html.Attributes.href
                (if m.mode == Face True then
                    "./parts.html?tab=back"

                 else
                    "./parts.html"
                )
            , Html.Attributes.title "Part by part"
            , attribute "aria-label" "Part by part"
            ]
            [ Ui.icon "Layers" ]
        ]


controls : Model -> List (Html Msg)
controls m =
    let
        s =
            m.watch

        key label action body =
            button [ class "key", onClick action, attribute "aria-label" label ] [ text body ]
    in
    [ div [ class "card watch-time" ]
        [ Ui.tool
            (if m.playing then
                "Pause"

             else
                "Play"
            )
            (if m.playing then
                "Pause"

             else
                "Play"
            )
            Play
        , Ui.choices "segmented" m.speed Speed [ ( 1, "1×" ), ( 60, "60×" ), ( 3600, "3600×" ), ( 86400, "1 day/s" ) ]
        , key "Set to the present time" AskNow "Now"
        , input [ Html.Attributes.type_ "datetime-local", value (Drive.dateText s.civil), attribute "aria-label" "Date and time in Geneva", onInput Date ] []
        ]
    , div [ class "card watch-keys" ]
        [ key "Chronograph start or stop"
            (Work Drive.chronoPush)
            (if s.chronoOn then
                "Stop"

             else if s.chrono > 0 then
                "Reset"

             else
                "Start"
            )
        , key "Split seconds"
            (Work Drive.chronoSplit)
            (if s.split == Nothing then
                "Split"

             else
                "Release"
            )
        , Html.span [ class "rule" ] []
        , button [ class "key", onClick Strike, attribute "aria-label" "Strike the time", attribute "data-sound" "" ] [ text "Strike" ]
        , Ui.choices "segmented" s.hoursOnly HoursOnly [ ( False, "Full" ), ( True, "Hours only" ) ]
        , button [ class "tool", onClick Sound, attribute "aria-label" "Sound", Ui.pressed m.soundOn, attribute "data-sound" "" ]
            [ Ui.icon
                (if m.soundOn then
                    "Volume2"

                 else
                    "VolumeX"
                )
            ]
        , button [ class "key", onClick (Work Drive.wind), attribute "aria-label" "Wind fully", Html.Attributes.disabled (s.strike /= Nothing || s.crown /= 0) ] [ text "Wind" ]
        ]
    ]


view : Model -> Shell.Screen Msg
view m =
    let
        current =
            case m.mode of
                Sequence step ->
                    Just step

                _ ->
                    Nothing

        modes =
            { active =
                case m.mode of
                    Sequence _ ->
                        Exploded.Sequence

                    Tray ->
                        Exploded.Tray

                    _ ->
                        Exploded.Stack
            , stack = Go Stack
            , tray = Go Tray
            , sequence = Go (modeFor m.steps (Navigation.Exploded Exploded.Sequence))
            }

        reference step =
            two step.first.number

        panel =
            case m.mode of
                Face back ->
                    Html.aside []
                        [ Layers.view (not back) m.layers Select Toggle (List.map (\g -> { id = g, name = layerName g, icon = "Layers" }) (groups m.parts))
                        , div [ class "details" ] [ Ui.btn "outline" (Go Stack) "Exploded view" [ Ui.icon "Layers", text "Exploded" ] ]
                        ]

                _ ->
                    Exploded.panel
                        { modes = modes, steps = m.steps, current = Maybe.map (.first >> .number) current, reference = reference, inspect = Inspect, metal = m.metal, finish = Finish }
                        (Exploded.study "Disassembly" "Compare the isolated component with its place in the assembly.")
                        (div [ class "details part-facts" ] (Maybe.map (.first >> facts) current |> Maybe.withDefault []))

        paired items =
            div [ class "paired" ] (items ++ [ Exploded.switch modes ])

        dock =
            case m.mode of
                Sequence step ->
                    [ paired (Guide.controls m.steps step (reference step) Nothing (Sequence >> Go)), Ui.hints "Drag to rotate" ]

                Stack ->
                    [ paired [ Exploded.separation m.spread Spread ], Ui.hints "Drag to rotate" ]

                Tray ->
                    [ paired [], Exploded.hint m.hover m.parts ]

                Face _ ->
                    controls m
    in
    { select = modeFor m.steps >> Go
    , playing = m.playing
    , comparing = False
    , header = { masthead = Html.a [ class "masthead", Html.Attributes.href "./", attribute "aria-label" "Running watch" ] [ Ui.icon "ArrowLeft", div [] [ h1 [] [ text "Solaria 9600C" ], div [ class "facts" ] [ text "Vacheron Constantin · calibre 3655" ] ] ], sidebar = Sidebar, notes = Notes, manual = Nothing, repository = Nothing }
    , panel =
        if m.showcase then
            text ""

        else
            panel
    , stage = Shell.packedStage (page m.mode) m.parts Hover Inspect
    , hud =
        if m.showcase then
            [ showcaseBar m ]

        else
            []
    , picker = text ""
    , tools =
        if m.showcase || m.mode == Tray then
            text ""

        else
            Ui.orbitTools m.focus
                Focus
                Camera
                (if Navigation.assembly (page m.mode) then
                    m.mode == Face True

                 else
                    m.reverse
                )
                Flip
                (Camera 0)
    , dock =
        if m.showcase then
            []

        else
            dock
    , extras =
        if m.notes then
            [ Ui.notes Profile.name
                Notes
                [ text "Independent, partial study of the Solaria (reference 9600C). Internal layouts are inferred. The chimes are synthesized. Times are Geneva winter time."
                , Ui.spec "Modelled parts" (String.fromInt (List.length m.parts))
                ]
            ]

        else
            []
    }


init : Navigation.Page -> Flags -> ( Model, Cmd Msg )
init destination flags =
    let
        steps =
            Plan.plan (\_ _ -> Nothing) flags.parts

        ( model, shown ) =
            send
                { parts = flags.parts
                , showcase = flags.showcase
                , steps = steps
                , mode = modeFor steps destination
                , layers = Layers.initial
                , watch = Model.rest
                , playing = True
                , speed = 1
                , strikeStart = Nothing
                , lastFrame = Nothing
                , soundOn = False
                , sidebar = False
                , focus = False
                , notes = False
                , spread = 82
                , metal = True
                , hover = 0
                , reverse = False
                }
    in
    ( model, Cmd.batch [ shown, Task.perform Now Time.now ] )


running : Model -> Bool
running m =
    m.playing || m.watch.strike /= Nothing || m.watch.press /= Nothing


main : Program Flags Model Msg
main =
    Shell.application
        { capabilities = Navigation.capabilities Navigation.Dial [ Navigation.Back, Navigation.Exploded Exploded.Stack ]
        , slug = .tab
        , init = init
        , update = Shell.timed running update
        , view = view
        , subscriptions =
            \m ->
                Sub.batch
                    [ strikeStarted StrikeStarted
                    , picked Inspect
                    , orbit Orbit
                    , if running m then
                        Browser.Events.onAnimationFrame Tick

                      else
                        Sub.none
                    ]
        , shortcut = shortcut
        , page = .mode >> page
        , restore = Restore
        , history =
            \msg ->
                case msg of
                    Restore _ ->
                        Shell.Restore

                    Orbit _ ->
                        Shell.Replace

                    _ ->
                        Shell.Push
        }
