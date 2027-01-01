module AssemblyTest exposing (suite)

import Assembly
import Expect
import Set
import Test exposing (Test, test)


suite : Test
suite =
    test "every component has a unique, stable ID" <|
        \_ ->
            let
                ids =
                    List.map .id Assembly.parts
            in
            Expect.all
                [ \_ -> Expect.notEqual [] ids
                , \_ -> Expect.equal False (List.member "" ids)
                , \_ -> Expect.equal (List.length ids) (Set.size (Set.fromList ids))
                ]
                ()
