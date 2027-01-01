module Strike.Moment exposing
    ( Moment
    , Sounding
    , at
    , blocked
    , blows
    , repeat
    , run
    , slide
    , sounding
    )

{-| The strikework at one moment: whether it is striking, what the racks have
read, and how far the pieces and the arbor have turned. Everything is a function
of the state.
-}

import State exposing (State, StrikeKind(..), StrikeMode(..))
import Strike.Plan as Plan exposing (Blow, Counts)
import Strike.Snails as Snails
import Strike.Supplied as Supplied


type alias Sounding =
    { kind : StrikeKind
    , elapsed : Float
    , counts : Counts
    , blows : List Blow
    , lifts : Int -- of the whole strike
    , duration : Float
    }


{-| Angles are counter-clockwise; a fallen piece has turned clockwise by a
twelfth of a turn for each lift it has still to give.
-}
type alias Moment =
    { seconds : Float
    , sounding : Maybe Sounding
    , slide : Float
    , arbor : Float -- lifts the strike arbor has turned since the barrels were full
    , hourPiece : Float
    , quarterPiece : Float
    , minutePiece : Float
    }


{-| The mode slide: -1 silence, 0 grande, 1 petite.
-}
slide : State -> Float
slide state =
    case state.slide of
        Just s ->
            s

        Nothing ->
            case state.mode of
                Silent ->
                    -1

                Grande ->
                    0

                Petite ->
                    1


reserveLifts : Float
reserveLifts =
    toFloat (Plan.liftsPerBarrelTurn * 11)


{-| The isolator holds the train: by hand, or with the barrels too low for the
longest strike.
-}
blocked : State -> Bool
blocked state =
    state.isolated || state.reserve.strike * reserveLifts < 35


sounding : State -> Maybe Sounding
sounding state =
    Maybe.andThen
        (\striking ->
            let
                release =
                    state.seconds - striking.elapsed

                counted =
                    Plan.counts striking.kind state.mode (Snails.read release)

                list =
                    case striking.kind of
                        AlarmStrike ->
                            Supplied.blows state

                        DateRepeat ->
                            Supplied.blows state

                        _ ->
                            Plan.blowTimes (Plan.sequence counted)

                lifts =
                    List.length list
            in
            if blocked state || lifts == 0 then
                Nothing

            else
                Just
                    { kind = striking.kind
                    , elapsed = striking.elapsed
                    , counts = counted
                    , blows = list
                    , lifts = lifts
                    , duration = Plan.duration (Plan.Counts lifts 0 0)
                    }
        )
        state.striking
        |> Maybe.andThen
            (\s ->
                if s.elapsed < s.duration then
                    Just s

                else
                    Nothing
            )


{-| What is sounding, blow by blow, in seconds after the release.
-}
blows : State -> List Blow
blows state =
    sounding state |> Maybe.map .blows |> Maybe.withDefault []


at : State -> Moment
at state =
    let
        now =
            sounding state

        rest =
            toFloat (round ((1 - state.reserve.strike) * reserveLifts))

        ( progress, fallen, counted ) =
            case now of
                Just s ->
                    ( Plan.progress (Plan.Counts s.lifts 0 0) s.elapsed
                    , clamp 0 1 (s.elapsed / Plan.fallTime)
                    , s.counts
                    )

                Nothing ->
                    ( 0, 0, Plan.Counts 0 0 0 )

        piece count before =
            let
                n =
                    toFloat count
            in
            -(pi / 6) * (n * fallen - clamp 0 n (progress - toFloat before))
    in
    { seconds = state.seconds
    , sounding = now
    , slide = slide state
    , arbor = rest + progress
    , hourPiece = piece counted.hours 0
    , quarterPiece = piece (3 * counted.quarters) counted.hours
    , minutePiece = piece counted.minutes (counted.hours + 3 * counted.quarters)
    }


{-| Start the sonnerie when the watch has run over a quarter since `before` (the
same state's earlier seconds), and put away a strike that has ended, taking what
it used from the strike barrels.
-}
run : Float -> State -> State
run before state =
    case state.striking of
        Just striking ->
            let
                done =
                    sounding state == Nothing

                used =
                    Maybe.map .lifts (sounding { state | striking = Just { striking | elapsed = 0 } })
                        |> Maybe.withDefault 0

                reserve =
                    state.reserve
            in
            if done then
                { state
                    | striking = Nothing
                    , reserve = { reserve | strike = max 0 (reserve.strike - toFloat used / reserveLifts) }
                }

            else
                state

        Nothing ->
            let
                quarter =
                    900 * toFloat (floor (state.seconds / 900))

                passed =
                    before < quarter && state.seconds - quarter < 5
            in
            if passed && state.mode /= Silent && not (blocked state) then
                { state | striking = Just { kind = Sonnerie, elapsed = state.seconds - quarter } }

            else
                state


{-| The pusher in the crown: a minute repeater, if nothing is striking.
-}
repeat : State -> State
repeat state =
    if state.striking /= Nothing || blocked state then
        state

    else
        { state | striking = Just { kind = Repeater, elapsed = 0 } }
