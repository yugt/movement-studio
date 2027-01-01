module Watch.Acoustics exposing (Hit, State, Swing, contacts, initial, play, toggle)

import Json.Encode as E


{-| The page reads `queue` only when it renders, which may be after several
updates. So it holds the latest batches of hits, numbered, and the speaker plays
those it has not played.
-}
type alias State =
    { enabled : Bool, queue : E.Value, batches : List ( Int, E.Value ), count : Int }


initial : State
initial =
    queued [] { enabled = False, queue = E.null, batches = [], count = 0 }


toggle : State -> State
toggle s =
    queued [] { s | enabled = not s.enabled }


queued : List ( Int, E.Value ) -> State -> State
queued batches s =
    let
        encode ( id, events ) =
            E.object [ ( "id", E.int id ), ( "events", events ) ]
    in
    { s | batches = batches, queue = E.object [ ( "batches", E.list encode batches ) ] }


type alias Hit =
    { clip : Int, delay : Float, gain : Float }


type alias Swing =
    { beats : Float, stroke : Float }


{-| The fork moves only during lift. Use stroke to detect contacts, but
time them in balance phase so a slow frame doesn't stretch a tick.
-}
contacts : Float -> { lift : Float, arc : Float, strength : Float, powered : Bool } -> Swing -> Swing -> List Hit
contacts seconds voice before after =
    let
        window =
            asin (min 1 (voice.lift / (2 * voice.arc))) / pi

        strike half index phase volume =
            let
                t =
                    toFloat half + phase

                beat =
                    toFloat half + 0.5 + (2 * phase - 1) * window
            in
            if before.stroke < t && t <= after.stroke then
                Just
                    { clip = 3 * modBy 2 half + index
                    , delay = seconds * clamp 0 1 ((beat - before.beats) / (after.beats - before.beats))
                    , gain = clamp 0.16 1 voice.strength * volume
                    }

            else
                Nothing

        impacts half =
            List.filterMap identity
                [ strike half 0 0.01 0.18
                , strike half
                    1
                    0.14
                    (if voice.powered then
                        0.135

                     else
                        0.025
                    )
                , strike half 2 0.9999 0.29
                ]
    in
    if seconds <= 0 || after.beats <= before.beats || after.stroke <= before.stroke then
        []

    else
        List.concatMap impacts (List.range (floor before.stroke) (floor after.stroke))


play : List Hit -> State -> State
play hits sound =
    if not sound.enabled || List.isEmpty hits then
        sound

    else
        let
            encode hit =
                E.object [ ( "clip", E.int hit.clip ), ( "delay", E.float hit.delay ), ( "gain", E.float hit.gain ) ]
        in
        queued (List.take 16 (( sound.count + 1, E.list encode hits ) :: sound.batches)) { sound | count = sound.count + 1 }
