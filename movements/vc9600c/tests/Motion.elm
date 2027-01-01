port module Motion exposing (main)

{-| The states of the whole watch that cad/motion.mjs tests for collisions, posed by Assembly as for the renderer.
To cover something new, add a scenario to the list.
-}

import Assembly
import Base.Strike
import Drive
import Json.Encode as E
import Model exposing (State)


port output : E.Value -> Cmd msg


type alias Sample =
    ( String, State )


rest : State
rest =
    Model.rest


each : Int -> (Int -> a) -> List a
each n f =
    List.map f (List.range 0 n)


{-| The state after the watch has run this long from the rest pose, every wheel moved on together.
-}
later : Float -> State -> State
later seconds s =
    { s | running = s.running + seconds, civil = s.civil + seconds / 86400 }


at : Int -> Int -> Int -> Int -> Int -> Float
at year month date hour minute =
    Drive.parseDate
        (String.fromInt year ++ "-" ++ two month ++ "-" ++ two date ++ "T" ++ two hour ++ ":" ++ two minute)
        |> Maybe.withDefault rest.civil


two : Int -> String
two =
    String.fromInt >> String.padLeft 2 '0'


fixed : Float -> String
fixed =
    (*) 1000 >> round >> toFloat >> (\x -> x / 1000) >> String.fromFloat


series : String -> Int -> (Float -> State) -> Float -> List Sample
series name n state step =
    each n (\i -> ( name ++ " " ++ fixed (toFloat i * step), state (toFloat i * step) ))


{-| Two full balance swings in fine steps, then a minute of the cage with the balance at many phases.
-}
beat : List Sample
beat =
    series "beat at s" 80 (\t -> later t rest) (2 / 3 / 80)
        ++ series "cage at s" 119 (\t -> later t rest) 0.5071


day : List Sample
day =
    series "a day, hour" 96 (\h -> later (h * 3600) rest) 0.2503


midnights : List Sample
midnights =
    [ ( 2025, 8, 29 ), ( 2025, 2, 28 ), ( 2025, 4, 30 ), ( 2025, 12, 31 ), ( 2028, 2, 28 ), ( 2028, 2, 29 ), ( 2099, 12, 31 ), ( 2100, 2, 28 ) ]
        |> List.concatMap
            (\( y, m, d ) ->
                series (String.fromInt y ++ "-" ++ two m ++ "-" ++ two d ++ " 23:58 plus s")
                    16
                    (\t -> later t { rest | civil = at y m d 23 58 })
                    15
            )


{-| Moon ages, sun and calendar positions across two lunations and a year.
-}
seasons : List Sample
seasons =
    series "moon, day" 44 (\d -> { rest | civil = rest.civil + d }) 1.341
        ++ series "year, day" 53 (\d -> { rest | civil = rest.civil + d }) 7.013


zones : List Sample
zones =
    series "zone from -12, hours" 130 (\z -> { rest | zone = z - 12 }) 0.2


reserve : List Sample
reserve =
    series "reserve used" 72 (\used -> { rest | reserve = 1 - used }) (1 / 72)


{-| Run a control's press through, as the page does, noting every step.
-}
watch : String -> Int -> Float -> State -> List Sample
watch name n dt state =
    each n identity
        |> List.foldl (\i ( s, done ) -> ( Drive.advance dt 1 s, ( name ++ " +" ++ fixed (toFloat i * dt) ++ " s", s ) :: done ))
            ( state, [] )
        |> Tuple.second
        |> List.reverse


chronograph : List Sample
chronograph =
    let
        started =
            Drive.chronoPush rest

        ran =
            Drive.advance 59 1 started

        split =
            Drive.chronoSplit ran

        released =
            Drive.chronoSplit (Drive.advance 7.3 1 split)

        stopped =
            Drive.chronoPush (Drive.advance 1 1 released)
    in
    watch "start" 24 0.025 started
        ++ series "running, s" 130 (\t -> Drive.advance t 1 { started | press = Nothing }) 0.5017
        ++ watch "minute step" 60 0.025 ran
        ++ watch "split" 24 0.025 split
        ++ watch "release" 24 0.025 released
        ++ watch "stop" 24 0.025 stopped
        ++ watch "reset" 24 0.025 (Drive.chronoPush (Drive.advance 1 1 stopped))
        ++ series "counter, minutes" 60 (\m -> { rest | chrono = m * 60, chronoOn = True }) 1.013


crown : List Sample
crown =
    let
        pulled =
            { rest | crown = 1 }
    in
    [ ( "crown out", pulled ) ]
        ++ series "setting, minutes" 120 (\m -> { pulled | civil = rest.civil + m / 1440 }) 1.3
        ++ series "setting, hours" 48 (\h -> { pulled | civil = rest.civil + h / 24 }) 0.5031
        ++ watch "winding" 125 0.0671 (Drive.wind { rest | reserve = 0.3 })


strikes : List Sample
strikes =
    [ ( "full", at 2025 8 29 12 59, False ), ( "short", at 2025 8 29 1 16, False ), ( "hours only", at 2025 8 29 11 44, True ) ]
        |> List.concatMap
            (\( name, civil, hoursOnly ) ->
                let
                    state =
                        Drive.struck { rest | civil = civil, hoursOnly = hoursOnly }
                in
                case state.strike of
                    Just strike ->
                        watch ("strike " ++ name) 120 (Base.Strike.duration strike / 120) state
                            ++ blowsOf name strike state

                    Nothing ->
                        []
            )


{-| A hammer is fast: look closely before and after the first blows and every eleventh.
-}
blowsOf : String -> Model.Strike -> State -> List Sample
blowsOf name strike state =
    Base.Strike.blows strike
        |> List.indexedMap Tuple.pair
        |> List.filter (\( i, _ ) -> i < 2 || modBy 11 i == 0)
        |> List.concatMap
            (\( _, { time } ) ->
                each 5
                    (\k ->
                        let
                            t =
                                time + toFloat (k - 3) * 0.02
                        in
                        ( "strike " ++ name ++ " +" ++ fixed t ++ " s", { state | strike = Just { strike | seconds = t } } )
                    )
            )


scenarios : List ( String, List Sample )
scenarios =
    [ ( "beat", beat )
    , ( "day", day )
    , ( "midnights", midnights )
    , ( "seasons", seasons )
    , ( "zones", zones )
    , ( "reserve", reserve )
    , ( "chronograph", chronograph )
    , ( "crown", crown )
    , ( "strike", strikes )
    ]


sample : Sample -> E.Value
sample ( label, state ) =
    E.object
        [ ( "label", E.string label )
        , ( "poses", E.list E.float (Assembly.poses state) )
        , ( "rolls", E.list E.float (Assembly.rolls state) )

        -- The mainspring is looked at five windings: it stays between arbor and drum wall at every one.
        , ( "flexed", flexed (Assembly.flexed { state | reserve = toFloat (round (state.reserve * 4)) / 4 }) )
        ]


{-| As the page receives it through its port.
-}
flexed : Assembly.Flexed -> E.Value
flexed { mainspring, hairspring } =
    let
        pack p =
            E.object
                [ ( "inner", E.float p.inner )
                , ( "pitch", E.float p.pitch )
                , ( "gap", E.float p.gap )
                , ( "transfer", E.float p.transfer )
                , ( "span", E.float p.span )
                , ( "turns", E.float p.turns )
                , ( "phase", E.float p.phase )
                ]

        rig r =
            E.object
                [ ( "inner", E.float r.inner )
                , ( "outer", E.float r.outer )
                , ( "start", E.float r.start )
                , ( "curb", E.float r.curb )
                , ( "active", E.float r.active )
                , ( "sweep", E.float r.sweep )
                , ( "bend", E.float r.bend )
                , ( "direction", E.float r.direction )
                ]
    in
    E.object
        [ ( "mainspring"
          , E.object
                [ ( "part", E.string mainspring.part )
                , ( "x", E.float mainspring.x )
                , ( "y", E.float mainspring.y )
                , ( "reference", pack mainspring.reference )
                , ( "current", pack mainspring.current )
                , ( "phase", E.float mainspring.phase )
                ]
          )
        , ( "hairspring"
          , E.object
                [ ( "part", E.string hairspring.part )
                , ( "x", E.float hairspring.x )
                , ( "y", E.float hairspring.y )
                , ( "angle", E.float hairspring.angle )
                , ( "rig", rig hairspring.rig )
                ]
          )
        ]


data : E.Value
data =
    E.object
        [ ( "moving", E.list E.string Assembly.moving )
        , ( "rolling", E.list E.string Assembly.rolling )
        , ( "scenarios"
          , E.list (\( name, samples ) -> E.object [ ( "name", E.string name ), ( "samples", E.list sample samples ) ]) scenarios
          )
        ]


main : Program () () Never
main =
    Platform.worker
        { init = \_ -> ( (), output data )
        , update = \msg _ -> never msg
        , subscriptions = \_ -> Sub.none
        }
