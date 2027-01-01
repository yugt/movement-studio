module Strike.Supplied exposing (blows)

{-| The entry for strikes whose blows other pieces count out: `DateRepeat`, read
from the date repeater's snails and timed in seconds after the release; the
strike train, the hammers and the sound then follow it like any other strike.
-}

import DateRepeater.Reading
import State exposing (State)
import Strike.Plan exposing (Blow)


blows : State -> List Blow
blows =
    DateRepeater.Reading.blows
