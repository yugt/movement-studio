module GoingTest exposing (suite)

import Base.Going as Going
import Base.Going.Barrel as Barrel
import Dict
import Expect
import Model exposing (State, Wheel, rest)
import Test exposing (Test, describe, test)
import Watch.Mainspring as Spring


angle : State -> String -> Float
angle s id =
    Dict.get id (Dict.fromList (Going.pose s)) |> Maybe.map .angle |> Maybe.withDefault 0


turnsAfter : Float -> String -> Float
turnsAfter seconds id =
    angle { rest | running = seconds, reserve = 1 - seconds / (72 * 3600) } id / (2 * pi)


wheel : String -> Maybe Wheel
wheel id =
    List.head (List.filter (\w -> w.id == id) Going.wheels)


{-| Pairs of wheels that share height and space without being meant to turn each other.
-}
clashes : List Wheel -> List ( String, String )
clashes wheels =
    let
        tip w =
            w.module_
                * (toFloat w.teeth
                    / 2
                    + (if w.teeth > 16 then
                        0.95

                       else
                        0.65
                      )
                  )

        meshed a b =
            List.member ( a.id, b.id ) Going.meshes || List.member ( b.id, a.id ) Going.meshes

        clash a b =
            (a.id < b.id)
                && (a.arbor /= b.arbor)
                && not (meshed a b)
                && (min (a.z + a.height) (b.z + b.height) - max a.z b.z > 0)
                && (sqrt ((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) < tip a + tip b)
    in
    List.concatMap (\a -> List.filterMap (\b -> [ b ] |> List.filter (clash a) |> List.head |> Maybe.map (\_ -> ( a.id, b.id ))) wheels) wheels


{-| A change of state turns every pair of the given meshes by their teeth, in opposite senses.
-}
driven : State -> List ( String, String ) -> Expect.Expectation
driven to pairs =
    let
        travel id =
            Maybe.map (\w -> toFloat w.teeth * (angle to w.arbor - angle rest w.arbor)) (wheel id)

        wrong ( a, b ) =
            case ( travel a, travel b ) of
                ( Just p, Just q ) ->
                    abs (p + q) > 1.0e-6 || abs p < 1.0e-6

                _ ->
                    True
    in
    Expect.equal [] (List.filter wrong pairs)


suite : Test
suite =
    describe "Base.Going"
        [ test "cage once a minute, clockwise from the back; centre once an hour, clockwise from the front" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1.0e-9) -(2 * pi) (Going.cageAngle 60)
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) -1 (turnsAfter 3600 "centre_wheel")
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 7.5 (turnsAfter 3600 "third")
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) -1 (turnsAfter (12 * 3600) "barrel_drum")
                    ]
                    ()
        , test "the train meshes turn by their teeth" <|
            \_ ->
                let
                    s =
                        { rest | running = 100 }

                    travel id =
                        Maybe.map (\w -> toFloat w.teeth * angle s w.arbor) (wheel id) |> Maybe.withDefault 0

                    sums =
                        List.map (\( a, b ) -> travel a + travel b)
                            [ ( "barrel_teeth", "intermediate_pinion" ), ( "intermediate_wheel", "centre_pinion" ), ( "centre_teeth", "third_pinion" ) ]
                in
                Expect.equal [] (List.filter (\v -> abs v > 1.0e-6) sums)
        , test "winding turns every wheel from the ratchet to the crown wheel" <|
            \_ ->
                driven { rest | reserve = 0.9 }
                    [ ( "ratchet", "idler_pinion" ), ( "idler_wheel", "transfer_2" ), ( "transfer_2", "transfer_1" ), ( "transfer_1", "crown_spur" ) ]
        , test "setting turns the wheels to the staff and leaves the train alone" <|
            \_ ->
                let
                    set =
                        { rest | crown = 1, civil = rest.civil + 20 / 1440 }
                in
                Expect.all
                    [ \_ -> driven set [ ( "corner", "setting_1" ), ( "setting_1", "setting_2" ), ( "setting_2", "setting_3" ), ( "setting_3", "setting_4" ), ( "setting_4", "staff_wheel" ) ]
                    , \_ -> Expect.equal [] (List.filter (\id -> abs (angle set id) > 1.0e-9) [ "centre_wheel", "third", "intermediate", "barrel_drum" ])
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) (-2 * pi / 3) (angle set "centre_staff")
                    ]
                    ()
        , test "six turns of the barrel hold 72 hours and the spring has them" <|
            \_ ->
                let
                    wound =
                        angle { rest | reserve = 0 } "ratchet_wheel" - angle rest "ratchet_wheel"
                in
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1.0e-9) 6 (wound / (2 * pi))
                    , \_ -> Expect.atLeast 6 (Spring.woundTurns Barrel.spring - Spring.unwoundTurns Barrel.spring)
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 6 ((Barrel.springPack 1).turns - (Barrel.springPack 0).turns)
                    , \_ ->
                        Expect.equal []
                            (List.filter
                                (\r ->
                                    let
                                        p =
                                            Barrel.springPack r
                                    in
                                    p.gap <= 0 || p.transfer < 0.8 || p.transfer > p.turns - 0.8
                                )
                                [ 0, 0.5, 1 ]
                            )
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 0 (angle { rest | running = 3600, reserve = 1 - 1 / 72 } "barrel_arbor")
                    ]
                    ()
        , test "no wheels share space unless they mesh" <|
            \_ -> Expect.equal [] (clashes Going.wheels)
        , test "a setting wheel raised to the centre wheel's height would be caught" <|
            \_ ->
                let
                    raised w =
                        if w.id == "setting_4" then
                            { w | z = 4.12 }

                        else
                            w
                in
                Expect.notEqual [] (clashes (List.map raised Going.wheels))
        , test "pulling the crown moves the stem out and the sliding pinion in" <|
            \_ ->
                let
                    shift s id =
                        Dict.get id (Dict.fromList (Going.pose s)) |> Maybe.map .x |> Maybe.withDefault 0

                    out =
                        { rest | crown = 1 }
                in
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1.0e-9) 0.8 (shift out "stem")
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) -0.75 (shift out "sliding_pinion")
                    , \_ -> Expect.greaterThan 0.1 (abs (angle out "setting_lever"))
                    , \_ -> Expect.equal [ "stem", "sliding_pinion" ] Going.rolling
                    ]
                    ()
        , test "the strike locks the crown when it is in" <|
            \_ ->
                let
                    strike =
                        Just { seconds = 0, hours = 3, quarters = 1, minutes = 2, full = True }
                in
                Expect.all
                    [ \_ -> Expect.greaterThan 0.1 (abs (angle { rest | strike = strike } "crown_lock"))
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 0 (angle rest "crown_lock")
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 0 (angle { rest | strike = strike, crown = 1 } "crown_lock")
                    ]
                    ()
        ]
