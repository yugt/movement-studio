module Strike exposing
    ( blows
    , fits
    , halt
    , heard
    , modeHandAngle
    , parts
    , pose
    , repeat
    , request
    , run
    , seats
    , setMode
    , studies
    )

{-| Strike barrels and train, governor, snails, racks, hammers, gongs, mode
slide and isolator.

The page needs three things from here: `run` after each advance of the clock,
`repeat` for the pusher in the crown, and `blows` with `State.striking.elapsed`
for the sound. `seats` go to the main plate; `modeHandAngle` to the mode hand.

-}

import Cad.Solid exposing (Solid)
import Civil
import Part exposing (Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State, StrikeKind(..), StrikeMode(..))
import Strike.Bridges as Bridges
import Strike.Hammers as Hammers
import Strike.Mode as Mode
import Strike.Moment as Moment
import Strike.Pieces as Pieces
import Strike.Plan as Plan exposing (Blow)
import Strike.Release as Release
import Strike.Train as Train
import Strike.Wheels as Wheels


{-| What is sounding, blow by blow, in seconds after the release.
-}
blows : State -> List Blow
blows =
    Moment.blows


{-| `run before state` starts the sonnerie when the clock has run over a quarter
since `before` seconds, and puts a finished strike away.
-}
run : Float -> State -> State
run =
    Moment.run


{-| The pusher in the crown.
-}
repeat : State -> State
repeat =
    Moment.repeat


request : StrikeKind -> State -> State
request =
    Moment.request


halt : State -> State
halt =
    Moment.halt


setMode : StrikeMode -> State -> State
setMode =
    Moment.setMode


heard : State -> State -> List { part : Float, hammer : Plan.Hammer }
heard =
    Moment.heard


seats : List Solid
seats =
    Mode.linkSlot :: Bridges.seats


{-| From its place in grande sonnerie, counter-clockwise seen from the time side.
-}
modeHandAngle : State -> Float
modeHandAngle state =
    Mode.handAngle (Moment.slide state)


parts : List Part
parts =
    Wheels.parts
        ++ Release.parts
        ++ Mode.parts
        ++ Pieces.parts
        ++ Hammers.parts
        ++ Train.parts
        ++ Bridges.parts


pose : State -> List ( String, Pose )
pose state =
    let
        m =
            Moment.at state
    in
    Wheels.pose m
        ++ Release.pose m { pusher = Mode.isolatorPusher m.slide, ratchet = Pieces.ratchetTurn m }
        ++ Mode.pose m { isolated = state.isolated, reserve = state.reserve.strike }
        ++ Pieces.pose m
        ++ Hammers.pose m
        ++ Train.pose m


fits : List Fit
fits =
    []


at : Int -> Int -> Float -> State
at hour minute second =
    State.initial (Civil.seconds { year = 2026, month = 3, day = 14, hour = hour, minute = minute, second = second })


{-| A strike `elapsed` seconds along. The watch's clock stands at 45 seconds past
the minute in every one, so that only the strikework moves between them and the
release still falls in that minute.
-}
striking : StrikeKind -> StrikeMode -> ( Int, Int ) -> Float -> State
striking kind mode ( hour, minute ) elapsed =
    let
        state =
            at hour minute 45
    in
    { state | mode = mode, striking = Just { kind = kind, elapsed = elapsed } }


steps : Float -> Float -> Int -> List Float
steps from to n =
    List.map (\i -> from + (to - from) * toFloat i / toFloat n) (List.range 0 n)


studies : List Study
studies =
    let
        -- The longest strike, 12:59 repeated: 12 hours, 3 quarters, 14 minutes.
        longest =
            striking Repeater Grande ( 12, 59 )

        blow i =
            0.5 + 0.8 * toFloat i
    in
    [ { name = "release and fall"
      , states = List.map longest (steps 0 0.5 10)
      }
    , { name = "gathering a full strike"
      , states =
            List.concatMap (\i -> [ longest (blow i + 0.36), longest (blow i + 0.6) ]) (List.range 0 34)
                -- One blow of each row closely.
                ++ List.concatMap (\i -> List.map longest (steps (blow i) (blow (i + 1)) 6)) [ 12, 21 ]
                ++ List.map longest (steps 28.4 28.9 2)
      }
    , { name = "sonnerie"
      , states =
            List.concatMap (\t -> [ striking Sonnerie Grande ( 3, 45 ) t, striking Sonnerie Petite ( 3, 45 ) t, striking Sonnerie Petite ( 6, 0 ) t ])
                (steps 0.2 12 7)
      }
    , { name = "every minute"
      , states = List.map (\i -> striking Repeater Silent ( 4, i ) 0.4) (List.range 0 59)
      }
    , { name = "surprise and hour star"
      , states = List.map (\s -> at 1 0 s) (steps -480 120 20)
      }
    , { name = "every hour"
      , states = List.map (\h -> striking Repeater Petite ( h, 59 ) 0.4) (List.range 1 12)
      }
    , { name = "mode change"
      , states =
            List.map
                (\s ->
                    let
                        state =
                            at 10 7 30
                    in
                    { state | slide = Just s }
                )
                (steps -1 1 24)
      }
    , { name = "button 86 on ramp 87"
      , states =
            List.concatMap
                (\mode ->
                    List.map
                        (\t ->
                            let
                                state =
                                    at 10 0 0
                            in
                            { state | mode = mode, seconds = state.seconds + t }
                        )
                        (steps -150 150 60)
                )
                [ Petite, Grande ]
      }
    , { name = "hour stop in petite sonnerie"
      , states =
            -- Withdrawn by pin 82, then passed by pin 35 on its way home.
            List.map (striking Repeater Petite ( 3, 20 )) (steps 0 0.6 24)
                ++ List.concatMap (\n -> List.map (striking Repeater Petite ( 3, 20 )) (steps (blow n) (blow (n + 1)) 12)) [ 1, 2 ]
      }
    , { name = "isolator"
      , states =
            List.map
                (\r ->
                    let
                        state =
                            at 10 7 30
                    in
                    { state | reserve = { going = 0.75, strike = r } }
                )
                [ 0, 0.02, 0.05, 0.75 ]
      }
    ]
