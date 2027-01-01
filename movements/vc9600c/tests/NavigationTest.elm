module NavigationTest exposing (suite)

import Expect
import Studio.Exploded as Exploded
import Studio.Navigation as Navigation exposing (Page(..))
import Studio.Shell as Shell
import Test exposing (Test, describe, test)
import Time


suite : Test
suite =
    let
        stack =
            Exploded Exploded.Stack

        tray =
            Exploded Exploded.Tray

        sequence =
            Exploded Exploded.Sequence

        simple =
            Navigation.capabilities Back [ Dial ]

        assembly =
            Navigation.capabilities Dial [ Back, stack ]
    in
    describe "Movement capabilities"
        [ test "no unsupported study or disassembly route is reachable" <|
            \_ ->
                [ "overlay", "meshing", "escapement", "cad", "exploded", "disassembly", "unknown" ]
                    |> List.map (Navigation.resolve simple)
                    |> Expect.equal (List.repeat 7 Back)
        , test "tray and sequence share one tab but only sequence has a deep link" <|
            \_ ->
                Expect.equal ( [ Dial, Back, stack ], [ "exploded", "exploded", "disassembly" ], sequence )
                    ( Navigation.available assembly, List.map Navigation.route [ stack, tray, sequence ], Navigation.resolve assembly "disassembly" )
        , test "an opt-in feature is listed once and its subviews never become extra tabs" <|
            \_ ->
                let
                    enabled =
                        Navigation.capabilities Back [ CadPart, Cad, Meshing, Meshing, Back ]
                in
                Expect.equal ( [ Back, Cad, Meshing ], Cad, True ) ( Navigation.available enabled, Navigation.resolve enabled "cad", Navigation.supports enabled CadPart )
        , test "frame timing starts at rest, ignores time reversal and caps stalls" <|
            \_ ->
                let
                    dt previous =
                        Shell.deltaMs (Maybe.map Time.millisToPosix previous) (Time.millisToPosix 1000)
                in
                List.map dt [ Nothing, Just 1010, Just 984, Just 1 ] |> Expect.equal [ 0, 0, 16, 250 ]
        ]
