module AcousticsTest exposing (suite)

import Acoustics
import Balance
import Expect
import Json.Decode as D
import Mainspring
import Profile
import Test exposing (Test, describe, test)
import Watch.Acoustics as Sound


suite : Test
suite =
    let
        reserve =
            0.75 * Mainspring.capacity

        start =
            Balance.initial reserve

        before =
            { start | beats = 0 }

        duration =
            2 / Profile.beatsPerSecond

        after =
            Balance.advance duration reserve before |> Tuple.first

        sound =
            Sound.toggle Sound.initial

        events state =
            D.decodeValue (D.field "batches" (D.list (D.field "events" (D.list (D.map2 Tuple.pair (D.field "clip" D.int) (D.field "delay" D.float)))))) state.queue
                |> Result.withDefault []
                |> List.concat
    in
    describe "ST36 sound"
        [ test "one cycle emits two compact triplets a beat apart" <|
            \_ ->
                let
                    hits =
                        events (Acoustics.advance duration True before after sound)
                in
                case List.map Tuple.second hits of
                    first :: _ :: third :: fourth :: _ :: _ :: [] ->
                        Expect.all
                            [ \_ -> Expect.equal [ 0, 1, 2, 3, 4, 5 ] (List.map Tuple.first hits)
                            , \_ -> Expect.within (Expect.Absolute 1.0e-6) (1 / 6) (fourth - first)
                            , \_ -> Expect.lessThan 0.012 (third - first)
                            ]
                            ()

                    _ ->
                        Expect.fail "Missing escapement contacts"
        , test "hits of two updates before one render are both queued" <|
            \_ ->
                let
                    hit clip =
                        [ { clip = clip, delay = 0, gain = 1 } ]
                in
                sound
                    |> Sound.play (hit 1)
                    |> Sound.play (hit 2)
                    |> events
                    |> List.map Tuple.first
                    |> List.sort
                    |> Expect.equal [ 1, 2 ]
        , test "the escapement keeps ticking during rundown" <|
            \_ ->
                let
                    coast =
                        Balance.advance duration 0 before |> Tuple.first
                in
                events (Acoustics.advance duration False before coast sound)
                    |> List.map Tuple.first
                    |> Expect.equal [ 0, 1, 2, 3, 4, 5 ]
        , test "mute, pause and a locked wheel are silent" <|
            \_ ->
                [ Acoustics.advance duration True before after Sound.initial
                , Acoustics.advance duration True before before sound
                , Acoustics.advance duration False before { after | held = True } sound
                ]
                    |> List.concatMap events
                    |> Expect.equal []
        ]
