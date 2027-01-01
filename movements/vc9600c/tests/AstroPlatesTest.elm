module AstroPlatesTest exposing (suite)

import Astro.Calendar
import Astro.Civil
import Astro.Plates as Plates
import Astro.Plates.Plan as Plan
import Astro.Sun
import Astro.Sun.Parts as SunParts
import Base.Plates as BasePlates
import Expect
import Exterior.Case.Links as Links
import Exterior.Case.Shape exposing (polar)
import Gear exposing (Point)
import Layout
import Model exposing (Pivot, State)
import Plates.Kit as Kit
import Test exposing (Test, describe, test)


holeAt : List ( Point, Float ) -> Pivot -> Float -> Bool
holeAt holes p radius =
    List.any (\( ( x, y ), r ) -> x == p.x && y == p.y && r >= radius - 1.0e-9) holes


hasPart : String -> Bool
hasPart id =
    List.any (\p -> p.id == id) Plates.parts


{-| A jewel at this place, whichever of two coaxial pivots it was made for.
-}
jewelAt : List Pivot -> Pivot -> Bool
jewelAt all p =
    List.any (\q -> q.x == p.x && q.y == p.y && q.side == p.side && hasPart ("jewel-" ++ q.id)) all


{-| Why the plates do not carry a pivot, if they do not.
-}
unborne : List Pivot -> Pivot -> Maybe String
unborne all p =
    let
        fail why =
            Just (p.id ++ ": " ++ why)
    in
    if p.side < 0 then
        if not (Kit.inside ( p.x, p.y ) Plates.modulePlate.outline) then
            fail "beyond the module plate"

        else if not (holeAt (Kit.bores Plates.modulePlate (List.map (\q -> ( q, Kit.Inside { from = 0, to = 0 } )) (List.filter (\q -> q.side < 0) all))) p p.radius) then
            fail "no hole in the module plate"

        else if p.jewel && not (jewelAt all p) then
            fail "no jewel"

        else
            Nothing

    else
        case List.filter (\( b, _ ) -> Kit.inside ( p.x, p.y ) b.outline) Plates.bridges of
            [ ( b, carried ) ] ->
                if p.z > b.face.to then
                    if hasPart ("astro.boss-" ++ p.id) then
                        Nothing

                    else
                        fail "no boss"

                else if p.z == b.face.to && not p.jewel then
                    -- stands on the bridge's face
                    Nothing

                else if not (holeAt (Kit.bores b carried) p p.radius) then
                    fail ("no hole in " ++ b.id)

                else if p.jewel && not (jewelAt all p || hasPart ("astro.bush-" ++ p.id)) then
                    fail "neither jewel nor bush"

                else
                    Nothing

            found ->
                fail (String.fromInt (List.length found) ++ " bridges over it")


weaklyHeld : Kit.Piece -> Bool
weaklyHeld b =
    let
        pins =
            List.filterMap Tuple.second b.screws

        plateHoles =
            Kit.bores Plates.modulePlate []
    in
    List.length b.screws
        < 2
        || List.length pins
        < 2
        -- the pillars stand on the module plate and the screws end inside it
        || b.seat
        /= Plates.modulePlate.face.to
        || Kit.screwTip b
        < Plates.modulePlate.face.from
        || not (List.all (\hole -> List.member hole plateHoles) (Kit.screwHoles b))
        || not (List.all (\( at, _ ) -> hasPart (b.id ++ "-screw-1") && Kit.inside at b.outline) b.screws)


{-| What a pillar of this radius would meet: a wheel of the civil or calendar works at any angle, or anything of
the sun works as it stands on days through the year.
-}
fouled : Float -> Point -> List String
fouled radius (( x, y ) as at) =
    let
        inBand from to =
            to > 8.6 && from < 9.98

        wheels =
            (Astro.Civil.wheels ++ Astro.Calendar.wheels)
                |> List.filter (\w -> inBand w.z (w.z + w.height))
                |> List.filter (\w -> sqrt ((w.x - x) ^ 2 + (w.y - y) ^ 2) < w.module_ * (toFloat w.teeth / 2 + 1) + radius)
                |> List.map .id

        sun =
            List.range 0 73
                |> List.concatMap (\i -> SunParts.bodies (later (5 * toFloat i)))
                |> List.filter (\b -> inBand b.from b.to && gap at b.a b.b < b.radius + radius)
                |> List.map .owner
    in
    wheels ++ sun


later : Float -> State
later days =
    let
        rest =
            Model.rest
    in
    { rest | civil = rest.civil + days }


gap : Point -> Point -> Point -> Float
gap ( x, y ) ( ax, ay ) ( bx, by ) =
    let
        ( dx, dy ) =
            ( bx - ax, by - ay )

        t =
            clamp 0 1 (((x - ax) * dx + (y - ay) * dy) / max 1.0e-12 (dx * dx + dy * dy))
    in
    sqrt ((x - ax - t * dx) ^ 2 + (y - ay - t * dy) ^ 2)


{-| A front bridge of the base with a hole where the screw goes.
-}
drilled : ( Float, Float ) -> Bool
drilled at =
    List.any (\p -> String.startsWith "plate-front-" p.id && List.any (\( hole, _ ) -> hole == at) p.holes) BasePlates.pieces


suite : Test
suite =
    describe "Astro.Plates"
        [ test "every pivot of the civil, calendar and sun works is carried" <|
            \_ ->
                List.filterMap (unborne Plates.served) Plates.served
                    |> Expect.equal []
        , test "a pivot planted where no bridge reaches is found" <|
            \_ ->
                unborne Plates.served { id = "planted", x = -17, y = 0, z = 10.17, side = 1, radius = 0.2, jewel = True }
                    |> Expect.notEqual Nothing
        , test "every bridge is held by two screws and two pins on pillars to the module plate" <|
            \_ ->
                Plates.bridges
                    |> List.map Tuple.first
                    |> List.filter weaklyHeld
                    |> List.map .id
                    |> Expect.equal []
        , test "a bridge left on one screw is found" <|
            \_ ->
                Plates.bridges
                    |> List.map (\( b, _ ) -> { b | screws = List.take 1 b.screws })
                    |> List.filter weaklyHeld
                    |> List.length
                    |> Expect.equal (List.length Plan.bridges)
        , test "the module plate is screwed into the base movement" <|
            \_ ->
                Plates.screwTargets
                    |> List.filter
                        (\( id, at ) ->
                            not (hasPart id && drilled at)
                        )
                    |> Expect.all
                        [ Expect.equal []
                        , \_ -> List.length Plates.screwTargets |> Expect.atLeast 4
                        ]
        , test "no pillar stands in the works" <|
            \_ ->
                Plan.bridges
                    |> List.concatMap .screws
                    |> List.concatMap (\( screw, pin ) -> fouled 0.55 screw ++ fouled 0.3 pin)
                    |> Expect.equal []
        , test "a pillar planted on the year wheel is found" <|
            \_ -> fouled 0.55 Layout.sunAxis |> Expect.notEqual []
        , test "the corrector's passage takes the pin's whole travel and breaks into no pivot or screw" <|
            \_ ->
                let
                    ( x, y ) =
                        polar 1 Plates.passage.bearing

                    broken =
                        Kit.bores Plates.modulePlate (List.map (\p -> ( p, Kit.Inside { from = 0, to = 0 } )) (List.filter (\p -> p.side < 0) Plates.served))
                            |> List.filter
                                (\( at, r ) ->
                                    gap at ( x * Plates.passage.inner, y * Plates.passage.inner ) ( x * 18, y * 18 )
                                        < Plates.passage.half
                                        + r
                                        + 0.2
                                )
                in
                Expect.all
                    [ \_ -> Expect.equal [] broken
                    , \_ -> Plates.passage.inner |> Expect.lessThan (18 - Links.zoneTravel 0.5 - 0.1)
                    ]
                    ()
        , test "the plate keeps inside the case" <|
            \_ -> Plates.plateRadius |> Expect.lessThan Layout.movementRadius
        ]
