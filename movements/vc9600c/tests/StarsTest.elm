module StarsTest exposing (suite)

import Base.Going as Going
import Base.Stars as Stars
import Base.Stars.Reserve as Reserve
import Base.Stars.Sidereal as Sidereal
import Dict
import Expect exposing (FloatingPointTolerance(..))
import Exterior.Back as Back
import Model exposing (Pose, State, Wheel)
import Show
import Sky
import Sky.Map
import Test exposing (Test, describe, test)


later : Float -> State
later days =
    let
        s =
            Model.rest
    in
    { s | civil = s.civil + days, running = days * 86400 }


wound : Float -> State
wound reserve =
    let
        s =
            later 0.3
    in
    { s | reserve = reserve }


angle : List ( String, Pose ) -> String -> Float
angle poses id =
    Dict.fromList poses |> Dict.get id |> Maybe.map .angle |> Maybe.withDefault 0


{-| Difference of two angles in radians, brought within half a turn.
-}
apart : Float -> Float -> Float
apart a b =
    degrees (Sky.wrap180 ((a - b) * 180 / pi))


{-| Seconds of sidereal time by which the train's chart is ahead of Show.sky.
-}
skyError : Float -> Float
skyError days =
    let
        s =
            later days
    in
    -- the chart turns clockwise about z, so a smaller angle is ahead
    -(apart (angle (Stars.pose s) "sidereal-sky-wheel") (angle (Back.pose s) "back-sky-disc")) * 86400 / (2 * pi)


partOf : String -> String
partOf wheel =
    Dict.fromList
        [ ( "setting_2", "setting_wheel_2" )
        , ( "sidereal-pinion-1", "sidereal-arbor-1" )
        , ( "sidereal-pinion-2", "sidereal-arbor-2" )
        , ( "sidereal-pinion-3", "sidereal-arbor-3" )
        , ( "reserve-inner-ring", "reserve-ring-wheel" )
        , ( "reserve-sun-pinion", "reserve-sun" )
        , ( "reserve-sun-wheel", "reserve-sun" )
        , ( "reserve-output-wheel", "reserve-carrier" )
        ]
        |> Dict.get wheel
        |> Maybe.withDefault wheel


find : String -> Maybe Wheel
find id =
    List.filter (\w -> w.id == id) (Stars.wheels ++ Going.wheels) |> List.head


{-| How far the pitch circles of a mesh have slid on each other, in teeth. The planets' meshes are taken
in the frame of the carrier.
-}
slip : State -> ( String, String ) -> Float
slip s ( a, b ) =
    case ( find a, find b ) of
        ( Just p, Just q ) ->
            let
                turned w =
                    angle (Stars.pose s ++ Going.pose s) (partOf w.id)

                frame =
                    if String.contains "planet" (a ++ b) then
                        angle (Stars.pose s) "reserve-carrier"

                    else
                        0

                sense =
                    if b == "reserve-inner-ring" || b == "reserve-ring" then
                        -1

                    else
                        1
            in
            ((turned p - frame) * toFloat p.teeth + sense * (turned q - frame) * toFloat q.teeth) / (2 * pi)

        _ ->
            1 / 0


reach : Wheel -> Float
reach w =
    w.module_
        * (toFloat w.teeth
            / 2
            + (if w.teeth > 16 then
                0.95

               else
                0.65
              )
          )


{-| Wheels of different arbors that share a depth and do not mesh, with the air between them. The two
internal rings are left out, and with them the ring wheel round the sun pinion and planets: the bake
checks what runs inside.
-}
tight : List Wheel -> List ( String, String )
tight list =
    let
        shares p q =
            min (p.z + p.height) (q.z + q.height) - max p.z q.z > -0.029

        meshing p q =
            List.member ( p.id, q.id ) Stars.meshes || List.member ( q.id, p.id ) Stars.meshes

        inRing p q =
            p.id == "reserve-ring-wheel" && List.member q.id [ "reserve-sun-pinion", "reserve-planet-1", "reserve-planet-2" ]

        near p q =
            (p.arbor /= q.arbor)
                && not (inRing p q || inRing q p)
                && shares p q
                && not (meshing p q)
                && (sqrt ((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) - reach p - reach q < 0.03)

        solid =
            List.filter (\w -> w.id /= "reserve-inner-ring" && w.id /= "reserve-ring") list

        mine id =
            String.startsWith "sidereal" id || String.startsWith "reserve" id
    in
    List.concatMap
        (\p ->
            List.filterMap
                (\q ->
                    if p.id < q.id && (mine p.id || mine q.id) && near p q then
                        Just ( p.id, q.id )

                    else
                        Nothing
                )
                solid
        )
        solid


{-| What turns or stands across several depths: a wheel that gives its axis, the depths, the radius there.
-}
shafts : List ( String, ( Float, Float ), Float )
shafts =
    [ ( "sidereal-pinion-1", ( 1.4, 4.07 ), 0.3 )
    , ( "sidereal-wheel-2", ( 1.4, 5.25 ), 0.3 )
    , ( "sidereal-pinion-3", ( 0.75, 5.25 ), 0.3 )
    , ( "reserve-output-wheel", ( 0.73, 4.86 ), 0.3 )
    , ( "reserve-sun-wheel", ( 2.7, 4.43 ), 0.5 )
    , ( "sidereal-idler", ( 0.75, 1.4 ), 0.3 )
    , ( "reserve-idler", ( 3.5, 4.68 ), 0.3 )

    -- the carrier's arm and studs sweep this
    , ( "reserve-output-wheel", ( 4.71, 4.86 ), 1.9 )
    ]


{-| Wheels that sweep through a shaft of another arbor. The differential's own wheels go round its shaft.
-}
crossed : List ( String, String )
crossed =
    let
        hits ( id, ( from, to ), radius ) =
            case find id of
                Just shaft ->
                    (Stars.wheels ++ Going.wheels)
                        |> List.filter
                            (\w ->
                                (w.arbor /= shaft.arbor)
                                    -- the toothed ring goes round outside all of them
                                    && (w.id /= "reserve-ring")
                                    && not (String.startsWith "reserve" id && List.member w.arbor [ "reserve-ring-wheel", "reserve-sun", "reserve-planet-1", "reserve-planet-2" ])
                                    && (min (w.z + w.height) to - max w.z from > 0)
                                    && (sqrt ((w.x - shaft.x) ^ 2 + (w.y - shaft.y) ^ 2) - reach w - radius < 0.03)
                            )
                        |> List.map (\w -> ( id, w.id ))

                Nothing ->
                    [ ( id, "missing" ) ]
    in
    List.concatMap hits shafts


inside : ( Float, Float ) -> List ( Float, Float ) -> Bool
inside ( x, y ) polygon =
    let
        crosses ( a, b ) ( c, d ) =
            (b > y) /= (d > y) && x < (c - a) * (y - b) / (d - b) + a
    in
    List.map2 crosses polygon (List.drop 1 polygon ++ List.take 1 polygon)
        |> List.filter identity
        |> List.length
        |> modBy 2
        |> (==) 1


{-| Whether the fixed pin is clear inside the turned ring's slot.
-}
pinFree : Float -> Bool
pinFree reserve =
    let
        turned =
            Reserve.ringAngle (wound reserve)

        ( cx, cy ) =
            ( Reserve.stop.radius * cos (degrees Reserve.stop.at - turned), Reserve.stop.radius * sin (degrees Reserve.stop.at - turned) )

        rim k =
            let
                a =
                    2 * pi * toFloat k / 24
            in
            ( cx + Reserve.stop.pin * cos a, cy + Reserve.stop.pin * sin a )
    in
    List.all (\k -> inside (rim k) Reserve.slot) (List.range 0 23)


suite : Test
suite =
    describe "Base.Stars"
        [ test "the train gains 0.014 s a day on sidereal time" <|
            \_ ->
                (24 / Sidereal.ratio / Sky.Map.siderealPerCivil - 1)
                    * 86400
                    |> Expect.within (Absolute 0.001) 0.014
        , test "the chart wheel keeps with Show.sky to that error over a year" <|
            \_ ->
                [ 0.25, 1, 40.3, 365 ]
                    |> List.map (\d -> skyError d - 0.014 * d)
                    |> List.map abs
                    |> List.maximum
                    |> Maybe.withDefault 1
                    |> Expect.lessThan 0.5
        , test "the chart is a minute ahead after about 4,300 days, not before 4,200" <|
            \_ ->
                ( skyError 4200 < 60, skyError 4400 > 60 )
                    |> Expect.equal ( True, True )
        , test "the reserve ring turns as Show.reserve from the wound arbor and the run barrel" <|
            \_ ->
                [ 0, 0.25, 0.5, 1 ]
                    |> List.map (\r -> angle (Stars.pose (wound r)) "reserve-ring" - degrees (Show.reserve (wound r) - Show.reserve Model.rest))
                    |> List.filter (\e -> abs e > 1.0e-6)
                    |> Expect.equal []
        , test "running alone turns arbor and barrel together and leaves the ring" <|
            \_ ->
                angle (Stars.pose (later 2.6)) "reserve-ring" |> Expect.within (Absolute 1.0e-6) 0
        , test "every mesh rolls without slip, running and wound" <|
            \_ ->
                let
                    s =
                        later 0.3
                in
                Stars.meshes
                    |> List.filter (\m -> abs (slip { s | reserve = 0.31 } m) > 1.0e-6)
                    |> Expect.equal []
        , test "the ring runs free over the stop pin from empty to full" <|
            \_ ->
                List.range 0 100
                    |> List.filter (\i -> not (pinFree (toFloat i / 100)))
                    |> Expect.equal []
        , test "the stop pin meets the slot's ends just beyond empty and full" <|
            \_ ->
                ( pinFree -0.01, pinFree 1.01 ) |> Expect.equal ( False, False )
        , test "wheels of different arbors clear each other, and the sky wheel stays under 2.5" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal [] (tight (Stars.wheels ++ Going.wheels))
                    , \_ -> find "sidereal-sky-wheel" |> Maybe.map reach |> Maybe.withDefault 9 |> Expect.lessThan 2.5
                    ]
                    ()
        , test "no wheel sweeps through another arbor or the planet carrier" <|
            \_ -> Expect.equal [] crossed
        , test "planted fault: the idler wheel raised to the third wheel's depth collides" <|
            \_ ->
                (Stars.wheels ++ Going.wheels)
                    |> List.map
                        (\w ->
                            if w.id == "reserve-idler" then
                                { w | z = 4.75 }

                            else
                                w
                        )
                    |> tight
                    |> List.isEmpty
                    |> Expect.equal False
        , test "every posed part exists and stands still at rest" <|
            \_ ->
                List.filter
                    (\( id, p ) -> not (List.any (\q -> q.id == id) Stars.parts) || abs p.angle + abs p.x + abs p.y > 1.0e-9)
                    (Stars.pose Model.rest)
                    |> Expect.equal []
        ]
