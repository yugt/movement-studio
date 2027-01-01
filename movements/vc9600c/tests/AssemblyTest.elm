module AssemblyTest exposing (suite)

import Assembly
import Expect
import Model
import Set
import Test exposing (Test, describe, test)


unique : List String -> Expect.Expectation
unique ids =
    Expect.equal (List.length ids) (Set.size (Set.fromList ids))


suite : Test
suite =
    describe "Assembly"
        [ test "ids are unique and not empty" <|
            \_ ->
                let
                    ids =
                        List.map .id Assembly.parts
                in
                Expect.all [ \_ -> unique ids, \_ -> Expect.equal False (List.member "" ids) ] ()
        , test "each moving part exists, is posed once and stands still at rest" <|
            \_ ->
                let
                    ids =
                        Set.fromList (List.map .id Assembly.parts)
                in
                Expect.all
                    [ \_ -> unique Assembly.moving
                    , \_ -> Expect.equal [] (List.filter (\id -> not (Set.member id ids)) Assembly.moving)
                    , \_ -> Expect.equal (4 * List.length Assembly.moving) (List.length (Assembly.poses Model.rest))
                    , \_ -> Expect.equal [] (List.filter (\v -> abs v > 1.0e-9) (Assembly.poses Model.rest))
                    ]
                    ()
        , test "each part turned by the stem exists" <|
            \_ ->
                let
                    ids =
                        Set.fromList (List.map .id Assembly.parts)
                in
                Expect.all
                    [ \_ -> Expect.equal [] (List.filter (\id -> not (Set.member id ids)) Assembly.rolling)
                    , \_ -> Expect.equal (List.map (always 0) Assembly.rolling) (Assembly.rolls Model.rest)
                    ]
                    ()
        , test "meshing wheels share a module and sit at their centre distance" <|
            \_ ->
                let
                    find id =
                        List.filter (\w -> w.id == id) Assembly.wheels |> List.head

                    wrong ( a, b ) =
                        case ( find a, find b ) of
                            ( Just p, Just q ) ->
                                let
                                    distance =
                                        sqrt ((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2)

                                    outside =
                                        p.module_ * toFloat (p.teeth + q.teeth) / 2

                                    inside =
                                        p.module_ * toFloat (abs (p.teeth - q.teeth)) / 2
                                in
                                abs (p.module_ - q.module_) > 1.0e-6 || min (abs (distance - outside)) (abs (distance - inside)) > 0.02

                            _ ->
                                True
                in
                Expect.equal [] (List.filter wrong Assembly.meshes)
        ]
