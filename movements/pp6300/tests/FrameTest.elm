module FrameTest exposing (suite)

import Expect
import Frame.Arrange as Arrange
import Modules
import Part exposing (Finish(..))
import Profile
import Test exposing (Test, describe, test)


ids : List String
ids =
    List.map (.part >> .id) Modules.parts


position : String -> Int
position id =
    List.indexedMap Tuple.pair ids
        |> List.filter (\( _, other ) -> other == id)
        |> List.head
        |> Maybe.map Tuple.first
        |> Maybe.withDefault -1


step : String -> String
step id =
    List.filter (\e -> e.part.id == id) Modules.parts
        |> List.head
        |> Maybe.map (.part >> .step)
        |> Maybe.withDefault "missing"


suite : Test
suite =
    describe "Frame"
        [ test "the stated jewel count is the modelled one" <|
            \_ ->
                Modules.parts
                    |> List.filter (\e -> e.part.finish == Ruby)
                    |> List.length
                    |> Expect.equal Profile.modelledJewels
        , test "screws come off with, and before, the bridge they hold" <|
            \_ ->
                ( step "screw-train-bridge-1", step "calendar-bridge-day-screw-0", position "screw-barrel-bridge-1" < position "barrel-bridge" )
                    |> Expect.equal ( step "train-bridge", step "calendar-bridge-day", True )
        , test "dial screws come off before the dials, and the main plate last" <|
            \_ ->
                ( position "dial-screw-time-1" < position "time-dial", position "time-dial" < position "barrel-bridge", List.head (List.reverse ids) )
                    |> Expect.equal ( True, True, Just "main-plate" )
        , test "an order that is not arranged would fail this" <|
            \_ ->
                Arrange.arrange (List.reverse Modules.parts)
                    |> List.reverse
                    |> List.head
                    |> Maybe.map (.part >> .id)
                    |> Expect.equal (Just "main-plate")
        ]
