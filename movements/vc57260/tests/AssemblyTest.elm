module AssemblyTest exposing (suite)

import Assembly
import Expect
import Test exposing (Test, describe, test)
import Watch.Disassembly as Plan


part id =
    { id = id, name = id, number = 0 }


ids steps =
    List.map (Plan.members >> List.map .id) steps


suite : Test
suite =
    describe "Removal steps"
        [ test "a pawl leaves with its own trip lever" <|
            \_ ->
                List.map part [ "rack_quarter", "pawl_0", "trip_0", "pawl_3", "trip_3", "fly" ]
                    |> Plan.plan Assembly.group
                    |> ids
                    |> Expect.equal [ [ "rack_quarter" ], [ "pawl_0", "trip_0" ], [ "pawl_3", "trip_3" ], [ "fly" ] ]
        , test "other neighbours stay separate" <|
            \_ ->
                List.map part [ "pawl_0", "trip_1", "hammer_1", "hammer_2", "trip_2", "pawl_2" ]
                    |> Plan.plan Assembly.group
                    |> List.length
                    |> Expect.equal 6
        ]
