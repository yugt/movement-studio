module YearTest exposing (suite)

{-| The year train: four figures from one year star, by pins that carry.
-}

import Expect
import Test exposing (Test, describe, test)
import Year


plain : Int -> List Float
plain y =
    List.map (toFloat << modBy 10) [ y // 1000, y // 100, y // 10, y ]


suite : Test
suite =
    describe "Four-digit year"
        [ test "every year from 1900 to 2500 shows its figures, whole" <|
            \_ ->
                List.filter
                    (\y ->
                        List.any identity (List.map2 (\a b -> abs (a - b) > 1.0e-9) (Year.digits (toFloat y)) (plain y))
                    )
                    (List.range 1900 2500)
                    |> Expect.equal []
        , test "2099 carries to 2100 with all three figures moving together" <|
            \_ ->
                case Year.digits 2099.5 of
                    [ th, h, t, u ] ->
                        Expect.all
                            [ \_ -> th |> Expect.within (Expect.Absolute 1.0e-9) 2
                            , \_ -> h |> Expect.all [ Expect.greaterThan 0.2, Expect.lessThan 0.8 ]
                            , \_ -> t |> Expect.all [ Expect.greaterThan 9.2, Expect.lessThan 9.8 ]
                            , \_ -> u |> Expect.within (Expect.Absolute 1.0e-9) 9.5
                            ]
                            ()

                    _ ->
                        Expect.fail "four figures"
        , test "outside a carry only the units move" <|
            \_ ->
                Year.digits 2027.5
                    |> Expect.equal [ 2, 0, 2, 7.5 ]
        ]
