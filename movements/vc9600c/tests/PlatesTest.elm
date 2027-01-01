module PlatesTest exposing (suite)

import Base.Plates as Plates
import Expect
import Model exposing (Pivot)
import Plates.Kit as Kit exposing (Piece)
import Test exposing (Test, describe, test)


{-| The pivots that neither a plate, a boss nor a stud holds, leaving out the ends known to be out of reach.
-}
unheld : List Pivot -> List String
unheld pivots =
    let
        borne id =
            List.any (\( p, _ ) -> p.id == id) Plates.bearings

        -- a spring or pin with its own stud is held from the back
        held p =
            borne p.id
                || Plates.studded p
                || (Plates.ownPin p && borne (String.replace "_front" "_back" p.id))
    in
    pivots
        |> List.filter (\p -> not (held p || List.member p.id Plates.blocked))
        |> List.map .id


{-| What is wrong with how a bridge is fixed: fewer than two screws, no steady pin, or a screw that does not go
into a hole of the plate below.
-}
loose : Piece -> List String
loose piece =
    let
        plates =
            Plates.mainPlate :: Plates.pieces

        lands ( at, _ ) =
            List.any
                (\below ->
                    (below.face.from <= Kit.screwTip piece)
                        && (Kit.screwTip piece <= below.face.to)
                        && Kit.inside at below.outline
                        && List.any (\( c, _ ) -> c == at) (Kit.bores below (Plates.carried below))
                )
                plates
    in
    List.filterMap identity
        [ if List.length piece.screws < 2 then
            Just (piece.id ++ " has fewer than two screws")

          else
            Nothing
        , if List.all (\( _, pin ) -> pin == Nothing) piece.screws then
            Just (piece.id ++ " has no steady pin")

          else
            Nothing
        ]
        ++ List.map (\_ -> piece.id ++ " has a screw that reaches no plate") (List.filter (lands >> not) piece.screws)


hasPart : String -> Bool
hasPart id =
    List.any (\p -> p.id == id) Plates.parts


suite : Test
suite =
    describe "Base plates"
        [ test "every declared arbor end is carried" <|
            \_ -> unheld Plates.declared |> Expect.equal []
        , test "the ends listed as out of reach are declared and really not carried" <|
            \_ ->
                Plates.blocked
                    |> List.filter
                        (\id ->
                            not (List.any (\p -> p.id == id) Plates.declared)
                                || List.any (\( p, _ ) -> p.id == id) Plates.bearings
                        )
                    |> Expect.equal []
        , test "every jewelled bearing has its ruby" <|
            \_ ->
                Plates.bearings
                    |> List.filter (\( p, _ ) -> p.jewel && not (hasPart ("jewel-" ++ p.id)))
                    |> List.map (\( p, _ ) -> p.id)
                    |> Expect.equal []
        , test "every bridge has two screws and a pin, into a plate that is there" <|
            \_ -> List.concatMap loose Plates.pieces |> Expect.equal []
        , test "the main plate is screwed to four case clamps" <|
            \_ ->
                List.range 1 4
                    |> List.filter (\i -> hasPart ("plate-clamp-screw-" ++ String.fromInt i))
                    |> List.length
                    |> Expect.equal 4
        , test "a planted stray pivot and a bridge left on one screw are reported" <|
            \_ ->
                let
                    stray =
                        { id = "stray", x = 30, y = 0, z = 1.4, side = -1, radius = 0.2, jewel = True }

                    oneScrew =
                        List.map (\p -> { p | screws = List.take 1 p.screws }) (List.take 1 Plates.pieces)
                in
                ( unheld [ stray ], List.length (List.concatMap loose oneScrew) )
                    |> Expect.equal ( [ "stray" ], 1 )
        ]
