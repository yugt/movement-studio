module Session exposing
    ( Entry
    , Flags
    , Model
    , Msg(..)
    , frame
    , groupIds
    , init
    , running
    , selected
    , update
    )

{-| What the page remembers, and what each message does to it. Anything that
moves the watch is in `model.watch`; the rest is how it is being looked at.
-}

import Alarm
import Civil
import DateRepeater
import Dict exposing (Dict)
import Exterior.Lugs
import Keyless.Turn as Turn
import Modules
import Pose exposing (Pose)
import Runtime
import State exposing (Corrector, Crown(..), Side(..), State, StrikeMode(..))
import Strike
import Strike.Plan exposing (Hammer(..))
import Studio.Exploded as Exploded
import Studio.Layers as Layers
import Studio.Navigation as Navigation
import Studio.Shell as Shell
import Task
import Time
import Watch.Acoustics as Sound
import Watch.Disassembly as Plan


type alias Entry =
    { number : Int
    , id : String
    , name : String
    , group : String
    , step : String
    , evidence : { class : String, source : String, note : String }
    }


type alias Flags =
    { parts : List Entry, tab : String, query : List ( String, String ) }


type alias Model =
    { watch : State
    , parts : List Entry
    , steps : List (Plan.Step Entry)
    , playing : Bool
    , live : Bool -- showing the browser's local time
    , speed : Float
    , zone : Time.Zone
    , lastFrame : Maybe Time.Posix
    , page : Navigation.Page
    , layers : Layers.State
    , step : Int
    , spread : Int
    , metal : Bool
    , reverse : Bool
    , hover : Int
    , sidebar : Bool
    , focus : Bool
    , notes : Bool
    , sound : Sound.State
    , sent : Dict String Pose
    , sentHidden : List String
    , sentTurn : Float
    }


type Msg
    = Go Navigation.Page
    | Restore Navigation.Page
    | Tick Time.Posix
    | Clock Time.Zone Time.Posix
    | Refresh
    | Sync
    | Play
    | Speed Float
    | Beat
    | Jump Float
    | Mode StrikeMode
    | AlarmSet Int
    | AlarmSwitch
    | SoundDate
    | Repeat
    | SetCrown Crown
    | Zone Int
    | Wind Float
    | Adjust Int
    | Correct Corrector
    | Section Exploded.Section
    | Select String
    | Hide String
    | Isolate
    | Inspect Int
    | Over Int
    | Spread Int
    | Finish Bool
    | Flip
    | Orbit { x : Float, y : Float }
    | Camera Float
    | ToggleSound
    | Sidebar
    | Focus
    | Notes
    | Key Shell.Shortcut


{-| `?at=2027-02-28T23:59:50&play=0&speed=5&mode=grande&zone=3`
-}
init : Navigation.Page -> Flags -> ( Model, Cmd Msg )
init page flags =
    let
        query name =
            List.filter (\( key, _ ) -> key == name) flags.query |> List.head |> Maybe.map Tuple.second

        at =
            query "at" |> Maybe.andThen Civil.parse

        start =
            State.initial (Maybe.withDefault 0 at)

        watch =
            { start
                | mode =
                    case query "mode" of
                        Just "grande" ->
                            Grande

                        Just "silent" ->
                            Silent

                        _ ->
                            start.mode
                , zoneHours = query "zone" |> Maybe.andThen String.toInt |> Maybe.withDefault 0
                , side = sideOf page
                , turn =
                    if sideOf page == CalendarSide then
                        1

                    else
                        0
            }

        model =
            { watch = watch
            , parts = flags.parts
            , steps = Plan.plan together flags.parts
            , playing = query "play" /= Just "0"
            , live = at == Nothing
            , speed = query "speed" |> Maybe.andThen String.toFloat |> Maybe.withDefault 1
            , zone = Time.utc
            , lastFrame = Nothing
            , page = page
            , layers = Layers.initial
            , step = 1
            , spread = 82
            , metal = True
            , reverse = False
            , hover = 0
            , sidebar = False
            , focus = False
            , notes = False
            , sound = Sound.initial
            , sent = Dict.empty
            , sentHidden = []
            , sentTurn = -1
            }

        ( ready, cmd ) =
            send model
    in
    ( ready
    , if model.live then
        Cmd.batch [ cmd, refresh ]

      else
        cmd
    )


together : Entry -> Entry -> Maybe String
together a b =
    if a.step /= "" && a.step == b.step then
        Just a.step

    else
        Nothing


sideOf : Navigation.Page -> Side
sideOf page =
    if page == Navigation.Back then
        CalendarSide

    else
        TimeSide


running : Model -> Bool
running m =
    m.playing || m.watch.slide /= Nothing || m.watch.push /= Nothing || Maybe.withDefault False (Maybe.map (\p -> p.elapsed < 0.8) m.watch.press) || (m.watch.turn /= 0 && m.watch.side == TimeSide) || (m.watch.turn /= 1 && m.watch.side == CalendarSide)


refresh : Cmd Msg
refresh =
    Task.perform identity (Task.map2 Clock Time.here Time.now)


localSeconds : Time.Zone -> Time.Posix -> Float
localSeconds zone now =
    let
        month =
            case Time.toMonth zone now of
                Time.Jan ->
                    1

                Time.Feb ->
                    2

                Time.Mar ->
                    3

                Time.Apr ->
                    4

                Time.May ->
                    5

                Time.Jun ->
                    6

                Time.Jul ->
                    7

                Time.Aug ->
                    8

                Time.Sep ->
                    9

                Time.Oct ->
                    10

                Time.Nov ->
                    11

                Time.Dec ->
                    12
    in
    Civil.seconds
        { year = Time.toYear zone now
        , month = month
        , day = Time.toDay zone now
        , hour = Time.toHour zone now
        , minute = Time.toMinute zone now
        , second = toFloat (Time.toSecond zone now) + toFloat (Time.toMillis zone now) / 1000
        }


{-| Send the renderer what has moved since the last time.
-}
frame : Model -> ( Model, Cmd Msg )
frame m =
    let
        now =
            Dict.fromList (Modules.pose m.watch)

        changed =
            Dict.toList now
                |> List.filter (\( id, p ) -> Dict.get id m.sent /= Just p)

        -- A part a module stops posing goes back to rest.
        rested =
            Dict.keys (Dict.diff m.sent now) |> List.map (\id -> ( id, Pose.still ))

        moved =
            changed ++ rested

        hidden =
            Modules.hidden m.watch

        next =
            { m | sent = now, sentTurn = m.watch.turn, sentHidden = hidden }

        move =
            if List.isEmpty moved && m.watch.turn == m.sentTurn then
                Cmd.none

            else
                Runtime.move (Exterior.Lugs.swing m.watch.turn) moved
    in
    if hidden == m.sentHidden then
        ( next, move )

    else
        ( next, Cmd.batch [ move, render next ] )


groupIds : Model -> List String
groupIds m =
    List.foldr
        (\p seen ->
            if List.member p.group seen then
                seen

            else
                p.group :: seen
        )
        []
        m.parts


{-| The part or group of parts the disassembly is at.
-}
selected : Model -> Plan.Step Entry
selected m =
    Plan.find m.step m.steps |> Maybe.withDefault (blankStep m)


blankStep : Model -> Plan.Step Entry
blankStep m =
    case m.steps of
        first :: _ ->
            first

        [] ->
            { ordinal = 1, first = Entry 1 "" "" "" "" { class = "", source = "", note = "" }, rest = [], name = "" }


render : Model -> Cmd Msg
render m =
    let
        ( mode, visible, chosen ) =
            case m.page of
                Navigation.Exploded Exploded.Sequence ->
                    ( "sequence", Plan.remaining (selected m) m.steps, Plan.members (selected m) )

                Navigation.Exploded Exploded.Stack ->
                    ( "stack", m.parts, [] )

                Navigation.Exploded Exploded.Tray ->
                    ( "tray", m.parts, [] )

                _ ->
                    ( "face", List.filter (\p -> not (Layers.isHidden p.group m.layers)) m.parts, [] )
    in
    Runtime.render
        { mode = mode
        , dial = (m.page == Navigation.Back) /= m.reverse
        , spread = m.spread
        , metal = m.metal
        , visible = List.filter (\p -> not (List.member p.id (Modules.hidden m.watch))) visible |> List.map .id
        , selected = List.map .id chosen
        , layer = m.layers.selection
        }


send : Model -> ( Model, Cmd Msg )
send m =
    let
        ( next, cmd ) =
            frame m
    in
    ( next, Cmd.batch [ render next, cmd ] )


withWatch : (State -> State) -> Model -> ( Model, Cmd Msg )
withWatch f m =
    frame { m | watch = f m.watch }


{-| The strikework after the clock has run from `before`: a quarter passed lets
off the sonnerie, and the blows struck in this frame of `real` seconds are
queued for the speaker.
-}
strike : Float -> Model -> State -> ( Model, Cmd Msg )
strike real m before =
    let
        watch =
            if m.watch.seconds == before.seconds then
                m.watch

            else
                -- The alarm lets go first; once it has sounded, its window
                -- turns white.
                Alarm.run before.seconds m.watch
                    |> Strike.run before.seconds
                    |> Alarm.settle m.watch

        hit blow =
            { clip =
                case blow.hammer of
                    Low ->
                        8

                    Middle ->
                        9

                    High ->
                        10
            , delay = real * blow.part
            , gain = 0.7
            }
    in
    frame { m | watch = watch, sound = Sound.play (List.map hit (Strike.heard before m.watch)) m.sound }


{-| Set the clock to another time. Nothing is struck for the quarters jumped
over, and a strike under way is put away.
-}
setClock : Float -> State -> State
setClock seconds watch =
    if abs (seconds - watch.seconds) > 5 then
        let
            halted =
                Strike.halt watch
        in
        { halted | seconds = seconds } |> Alarm.settle watch

    else
        { watch | seconds = seconds }


{-| Leaving the local time behind: by pausing, jumping or changing speed.
-}
adrift : Model -> Model
adrift m =
    { m | live = False }


go : Navigation.Page -> Model -> ( Model, Cmd Msg )
go page m =
    let
        watch =
            m.watch

        next =
            { m
                | page = page
                , layers = Layers.navigate m.page page m.layers
                , watch =
                    if Navigation.assembly page then
                        { watch | side = sideOf page }

                    else
                        watch
                , reverse = False
                , sidebar = False
                , notes = False
                , hover = 0
            }

        ( sent, cmd ) =
            send next
    in
    ( sent
    , if Navigation.assembly page && Navigation.assembly m.page then
        cmd

      else
        Cmd.batch [ cmd, Runtime.camera 0 ]
    )


update : Msg -> Model -> ( Model, Cmd Msg )
update msg m =
    case msg of
        Go page ->
            go page m

        Restore page ->
            go page m

        Tick now ->
            let
                real =
                    Shell.deltaMs m.lastFrame now / 1000

                watch =
                    State.advance
                        { real = real
                        , watch =
                            if m.playing then
                                real * m.speed

                            else
                                0
                        }
                        m.watch
            in
            strike real
                { m
                    | lastFrame = Just now
                    , watch =
                        if m.live && m.playing && watch.reserve.going > 0 then
                            { watch | seconds = localSeconds m.zone now }

                        else
                            watch
                }
                m.watch

        Clock zone now ->
            if m.live && m.watch.reserve.going > 0 then
                frame
                    { m
                        | zone = zone
                        , watch = setClock (localSeconds zone now) m.watch
                    }

            else
                ( { m | zone = zone }, Cmd.none )

        Refresh ->
            ( m, refresh )

        Sync ->
            ( { m | live = True, playing = True, speed = 1 }, refresh )

        Play ->
            ( adrift { m | playing = not m.playing }, Cmd.none )

        Speed speed ->
            ( adrift { m | speed = speed, playing = True }, Cmd.none )

        Beat ->
            strike 0
                (adrift { m | playing = False, watch = State.advance { real = 0, watch = 3600 / toFloat 25200 } m.watch })
                m.watch

        Jump seconds ->
            withWatch (\w -> setClock (w.seconds + seconds) w) (adrift m)

        Mode mode ->
            withWatch (Strike.setMode mode) m

        Repeat ->
            -- The strike needs the clock running.
            withWatch Strike.repeat { m | playing = True, lastFrame = Nothing }

        AlarmSet quarters ->
            withWatch (Alarm.set quarters) m

        AlarmSwitch ->
            -- A ringing alarm needs the clock running.
            withWatch Alarm.toggle m

        SoundDate ->
            withWatch DateRepeater.press { m | playing = True, lastFrame = Nothing }

        SetCrown crown ->
            -- Pulling the crown out to A also puts an armed alarm off.
            withWatch
                (\w ->
                    { w | crown = crown }
                        |> (if crown == AlarmSetting && w.alarm.armed then
                                Alarm.toggle

                            else
                                identity
                           )
                )
                m

        Wind turns ->
            withWatch (Turn.crown turns) m

        Adjust minutes ->
            withWatch (Turn.setHands (60 * toFloat minutes)) (adrift m)

        Correct which ->
            withWatch (Turn.correct which) m

        Zone by ->
            withWatch (\w -> { w | zoneHours = modBy 24 (w.zoneHours + by), push = Just { ahead = by > 0, elapsed = 0 } }) m

        Section section ->
            go (Navigation.Exploded section) m

        Select group ->
            send { m | layers = Layers.select (groupIds m) group m.layers, sidebar = False }

        Hide group ->
            send { m | layers = Layers.toggle group m.layers }

        Isolate ->
            send { m | layers = Layers.isolate (groupIds m) m.layers }

        Inspect n ->
            go (Navigation.Exploded Exploded.Sequence) { m | step = (Plan.find n m.steps |> Maybe.map (.first >> .number)) |> Maybe.withDefault n }

        Over n ->
            ( { m | hover = n }, Cmd.none )

        Spread spread ->
            send { m | spread = spread }

        Finish metal ->
            send { m | metal = metal }

        Flip ->
            if Navigation.assembly m.page then
                go (Navigation.face (m.page == Navigation.Back)) m

            else
                send { m | reverse = not m.reverse }

        Orbit angles ->
            -- Dragging round to the other face changes the side in the panel.
            let
                calendar =
                    Navigation.dialSide (m.page == Navigation.Back) angles

                page =
                    if calendar then
                        Navigation.Back

                    else
                        Navigation.Dial

                watch =
                    m.watch
            in
            if not (Navigation.assembly m.page) || page == m.page then
                ( m, Cmd.none )

            else
                -- The drag has already turned the view, so the case does not swing.
                ( { m | page = page, watch = { watch | side = sideOf page } }, Cmd.none )

        Camera factor ->
            ( m, Runtime.camera factor )

        ToggleSound ->
            ( { m | sound = Sound.toggle m.sound }, Cmd.none )

        Sidebar ->
            ( Shell.sidebar m, Cmd.none )

        Focus ->
            ( Shell.focus m, Cmd.none )

        Notes ->
            ( { m | notes = not m.notes }, Cmd.none )

        Key key ->
            case key of
                Shell.Escape ->
                    if m.notes then
                        update Notes m

                    else if m.sidebar then
                        update Sidebar m

                    else if m.focus then
                        update Focus m

                    else if Navigation.assembly m.page then
                        send { m | layers = Layers.initial }

                    else
                        go Navigation.Dial m

                Shell.Move by ->
                    case Plan.at ((selected m).ordinal + by) m.steps of
                        Just target ->
                            if m.page == Navigation.Exploded Exploded.Sequence then
                                send { m | step = target.first.number }

                            else
                                ( m, Cmd.none )

                        Nothing ->
                            ( m, Cmd.none )
