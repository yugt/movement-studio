module Strike.Plan exposing
    ( Blow
    , Counts
    , Hammer(..)
    , Reading
    , beat
    , blowTimes
    , counts
    , duration
    , fallTime
    , liftsPerBarrelTurn
    , progress
    , sequence
    , total
    )

{-| What a strike sounds, and when: pure arithmetic on what the racks have
read. Every blow is one lift, a twelfth of a turn of the strike arbor.
-}

import Layout
import State exposing (StrikeKind(..), StrikeMode(..))


type Hammer
    = Low
    | Middle
    | High


{-| `at` is in seconds after the release.
-}
type alias Blow =
    { at : Float, hammer : Hammer }


{-| What the three feelers found: hours 1 to 12, quarters 0 to 3, minutes 0 to 14.
-}
type alias Reading =
    { hour : Int, quarter : Int, minute : Int }


{-| Rack steps that fall, each the number of times it is to be sounded.
-}
type alias Counts =
    { hours : Int, quarters : Int, minutes : Int }


counts : StrikeKind -> StrikeMode -> Bool -> Reading -> Counts
counts kind mode hoursFree r =
    let
        -- The hour rocker falls only with its stop out of the way.
        hours =
            if hoursFree then
                r.hour

            else
                0
    in
    case ( kind, mode ) of
        ( Sonnerie, Silent ) ->
            Counts 0 0 0

        ( Sonnerie, _ ) ->
            Counts hours r.quarter 0

        -- The alarm sounds what the repeater would at its release.
        ( AlarmStrike, _ ) ->
            Counts r.hour r.quarter r.minute

        ( Repeater, _ ) ->
            Counts hours r.quarter r.minute

        -- Their blows come from Strike.Supplied.
        _ ->
            Counts 0 0 0


total : Counts -> Int
total c =
    c.hours + 3 * c.quarters + c.minutes


{-| The racks have fallen this long after the release, in seconds.
-}
fallTime : Float
fallTime =
    0.3


gatherFrom : Float
gatherFrom =
    0.5


{-| Seconds a blow: one lift.
-}
beat : Float
beat =
    0.8


{-| The part of a lift at which a tooth lets its pallet go, and the pin has room
to swing on toward the arbor.
-}
letGo : Float
letGo =
    0.65


{-| The hammers in the order they sound: hours low, each quarter high, low,
middle, minutes high.
-}
sequence : Counts -> List Hammer
sequence c =
    List.repeat c.hours Low
        ++ List.concat (List.repeat c.quarters [ High, Low, Middle ])
        ++ List.repeat c.minutes High


blowTimes : List Hammer -> List Blow
blowTimes =
    List.indexedMap (\k hammer -> Blow (gatherFrom + (toFloat k + letGo) * beat) hammer)


{-| How many lifts the arbor has turned `elapsed` seconds after the release.
-}
progress : Counts -> Float -> Float
progress c elapsed =
    clamp 0 (toFloat (total c)) ((elapsed - gatherFrom) / beat)


{-| From the release until the train stands again.
-}
duration : Counts -> Float
duration c =
    if total c == 0 then
        0

    else
        gatherFrom + toFloat (total c) * beat + 0.2


{-| Lifts the strikework barrels give in one turn of their drum.
-}
liftsPerBarrelTurn : Int
liftsPerBarrelTurn =
    Layout.strike.liftsPerLifterTurn * Layout.strikeDrum.teeth // Layout.lifterPinion.teeth
