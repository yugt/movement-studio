module StrikeTest exposing (suite)

import Base.Strike as Strike
import Base.Strike.Kinematics as Kinematics exposing (Kind(..))
import Base.Strike.Racks as Racks
import Cad.Solid exposing (Solid(..))
import Dict exposing (Dict)
import Expect
import Model exposing (Part, Pose, State)
import Test exposing (Test, describe, test)


type alias Point =
    ( Float, Float )



-- Geometry


turnAbout : Point -> Float -> Point -> Point
turnAbout ( cx, cy ) a ( x, y ) =
    ( cx + (x - cx) * cos a - (y - cy) * sin a, cy + (x - cx) * sin a + (y - cy) * cos a )


posed : Pose -> Point -> Point
posed p ( x, y ) =
    ( p.x + x * cos p.angle - y * sin p.angle, p.y + x * sin p.angle + y * cos p.angle )


edges : List Point -> List ( Point, Point )
edges loop =
    List.map2 Tuple.pair loop (List.drop 1 loop ++ List.take 1 loop)


crosses : Point -> ( Point, Point ) -> Bool
crosses ( x, y ) ( ( ax, ay ), ( bx, by ) ) =
    (ay > y) /= (by > y) && x < ax + (y - ay) * (bx - ax) / (by - ay)


inside : Point -> List ( Point, Point ) -> Bool
inside p sides =
    List.foldl
        (\e n ->
            if crosses p e then
                not n

            else
                n
        )
        False
        sides


segmentDistance : Point -> ( Point, Point ) -> Float
segmentDistance ( x, y ) ( ( ax, ay ), ( bx, by ) ) =
    let
        ( dx, dy ) =
            ( bx - ax, by - ay )

        t =
            clamp 0 1 (((x - ax) * dx + (y - ay) * dy) / max 1.0e-12 (dx * dx + dy * dy))
    in
    sqrt ((x - ax - t * dx) ^ 2 + (y - ay - t * dy) ^ 2)


nearest : Point -> List ( Point, Point ) -> Float
nearest p =
    List.foldl (\e d -> min d (segmentDistance p e)) 1000



-- Flat slabs of a solid


{-| `loops` bound the slab (even-odd); each of `cuts` is a region taken out of it.
-}
type alias Slab =
    { z0 : Float, z1 : Float, loops : List (List Point), cuts : List (List (List Point)) }


ring : Point -> Float -> List Point
ring ( x, y ) r =
    List.map (\i -> ( x + r * cos (2 * pi * toFloat i / 24), y + r * sin (2 * pi * toFloat i / 24) )) (List.range 0 23)


slabs : Solid -> List Slab
slabs solid =
    case solid of
        Prism p ->
            [ Slab p.zMin (p.zMin + p.height) (p.outline :: p.holes) [] ]

        Profile p ->
            [ Slab p.zMin (p.zMin + p.height) (List.map List.concat p.loops ++ List.map (\( at, r ) -> ring at r) p.bores) [] ]

        Cylinder c ->
            [ Slab c.zMin
                (c.zMin + c.height)
                (ring ( c.x, c.y ) c.radius
                    :: (if c.bore > 0 then
                            [ ring ( c.x, c.y ) c.bore ]

                        else
                            []
                       )
                )
                []
            ]

        Revolve r ->
            let
                heights =
                    List.map Tuple.second r.profile
            in
            [ Slab (r.z + (List.minimum heights |> Maybe.withDefault 0))
                (r.z + (List.maximum heights |> Maybe.withDefault 0))
                [ ring ( r.x, r.y ) (List.maximum (List.map Tuple.first r.profile) |> Maybe.withDefault 0) ]
                []
            ]

        Fuse items ->
            List.concatMap slabs items

        Cut base tools ->
            let
                holes =
                    List.concatMap slabs tools
            in
            List.map (\s -> { s | cuts = s.cuts ++ List.map .loops holes }) (slabs base)

        _ ->
            []


type alias Shape =
    { z0 : Float
    , z1 : Float
    , sides : List ( Point, Point )
    , loops : List ( Point, Point )
    , cuts : List (List ( Point, Point ))
    , samples : List Point
    , box : ( Point, Point )
    }


filled : List ( Point, Point ) -> List (List ( Point, Point )) -> Point -> Bool
filled loops cuts p =
    inside p loops && not (List.any (inside p) cuts)


shape : Pose -> Slab -> Shape
shape pose s =
    let
        placed =
            List.concatMap (List.map (posed pose) >> edges)

        loops =
            placed s.loops

        cuts =
            List.map placed s.cuts

        sides =
            loops ++ List.concat cuts

        along ( ( ax, ay ), ( bx, by ) ) =
            let
                n =
                    max 1 (ceiling (sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2) / 0.08))
            in
            List.map (\i -> ( ax + (bx - ax) * toFloat i / toFloat n, ay + (by - ay) * toFloat i / toFloat n )) (List.range 0 (n - 1))

        samples =
            List.filter (\p -> not (List.any (inside p) cuts)) (List.concatMap along loops)
                ++ List.filter (\p -> inside p loops) (List.concatMap along (List.concat cuts))

        xs =
            List.map Tuple.first samples

        ys =
            List.map Tuple.second samples

        low =
            List.minimum >> Maybe.withDefault 0

        high =
            List.maximum >> Maybe.withDefault 0
    in
    Shape s.z0 s.z1 sides loops cuts samples ( ( low xs, low ys ), ( high xs, high ys ) )


within : ( Point, Point ) -> Point -> Bool
within ( ( x0, y0 ), ( x1, y1 ) ) ( x, y ) =
    x > x0 && x < x1 && y > y0 && y < y1


{-| A boundary point of one lies deeper than `depth` inside the other.
-}
digs : Float -> Shape -> Shape -> Bool
digs depth a b =
    List.any (\p -> within b.box p && filled b.loops b.cuts p && nearest p b.sides > depth) a.samples


collide : Shape -> Shape -> Bool
collide a b =
    let
        ( ( ax0, ay0 ), ( ax1, ay1 ) ) =
            a.box

        ( ( bx0, by0 ), ( bx1, by1 ) ) =
            b.box
    in
    (min a.z1 b.z1 - max a.z0 b.z0 > 0.005)
        && (min ax1 bx1 > max ax0 bx0)
        && (min ay1 by1 > max ay0 by0)
        && (digs 0.02 a b || digs 0.02 b a)



-- The strike


clock : Int -> State
clock minutes =
    let
        rest =
            Model.rest
    in
    { rest | civil = 9372 + (toFloat minutes + 0.5) / 1440 }


request : Int -> Int -> Int -> Bool -> { hours : Int, quarters : Int, minutes : Int, full : Bool }
request h q m full =
    { hours = h, quarters = q, minutes = m, full = full }


striking : Bool -> Float -> State
striking full seconds =
    let
        start =
            clock (12 * 60 + 59)
    in
    { start | strike = Just { seconds = seconds, hours = 12, quarters = 3, minutes = 14, full = full }, hoursOnly = not full }


count : Kind -> List Kinematics.Blow -> Int
count kind =
    List.filter (\b -> b.kind == kind) >> List.length



-- Reading the snails


{-| The turn at which the beak of a feeler first meets one of the outlines, and the reading nearest to it.
-}
fall : Racks.Feeler -> List ( List Point, Float ) -> List Int -> Int
fall f snails readings =
    let
        sides =
            List.map (\( outline, turn ) -> edges (List.map (turnAbout f.about turn) outline)) snails

        touches angle =
            let
                ( tx, ty ) =
                    Racks.tipAt f angle

                ( ex, ey ) =
                    turnAbout f.axis (degrees angle) f.elbow

                ( fx, fy ) =
                    turnAbout f.axis (degrees angle) f.rest

                d =
                    sqrt ((ex - fx) ^ 2 + (ey - fy) ^ 2)

                ( nx, ny ) =
                    ( -(ey - fy) / d * 0.035, (ex - fx) / d * 0.035 )
            in
            List.any (\p -> List.any (inside p) sides) [ ( tx, ty ), ( tx + nx, ty + ny ), ( tx - nx, ty - ny ) ]

        search low high n =
            if n == 0 then
                high

            else if touches ((low + high) / 2) then
                search low ((low + high) / 2) (n - 1)

            else
                search ((low + high) / 2) high (n - 1)

        top =
            (List.maximum (List.map f.angle readings) |> Maybe.withDefault 0) + 2

        found =
            search 0 top 14
    in
    List.sortBy (\r -> abs (f.angle r - found)) readings
        |> List.head
        |> Maybe.withDefault -1


partPose : State -> String -> Pose
partPose state id =
    Dict.get id (Dict.fromList (Strike.pose state)) |> Maybe.withDefault Model.still


{-| Angle of a snail from where its outline is drawn.
-}
absolute : State -> String -> Float
absolute state id =
    (partPose state id).angle
        + (if id == "strike_hour_snail" then
            Racks.starTurn Model.rest

           else
            Racks.centreTurn Model.rest
          )


minutesRead : State -> Float -> Float -> Int
minutesRead state snailLag surpriseJump =
    let
        turn =
            absolute state "strike_minute_snail" + snailLag
    in
    fall Racks.minuteFeeler
        [ ( Racks.minuteSnail, turn )
        , ( List.concatMap Racks.surpriseOutline [ 0 ], turn + surpriseJump )
        , ( Racks.surpriseOutline 1, turn + surpriseJump )
        , ( Racks.surpriseOutline 2, turn + surpriseJump )
        , ( Racks.surpriseOutline 3, turn + surpriseJump )
        ]
        (List.range 0 14)


read : Int -> ( Int, Int, Int )
read minutes =
    let
        state =
            clock minutes

        angle =
            absolute state
    in
    ( fall Racks.hourFeeler [ ( Racks.hourSnail, angle "strike_hour_snail" ) ] (List.range 1 12)
    , fall Racks.quarterFeeler [ ( Racks.quarterSnail, angle "strike_quarter_snail" ) ] (List.range 0 3)
    , minutesRead state 0 (angle "strike_surprise" - angle "strike_minute_snail")
    )


expected : Int -> ( Int, Int, Int )
expected minutes =
    ( modBy 12 (minutes // 60 + 11) + 1, modBy 60 minutes // 15, modBy 15 minutes )



-- Clearances


partSlabs : Dict String (List Slab)
partSlabs =
    Strike.parts |> List.map (\p -> ( String.dropLeft 7 p.id, slabs p.solid )) |> Dict.fromList


{-| Pairs that are meant to touch: teeth and pallets, meshes, beaks on snails, pins in slots and the like.
-}
contacts : List ( String, String )
contacts =
    [ ( "pallet_4", "hour_piece" )
    , ( "pallet_4", "quarter_piece" )
    , ( "pallet_3", "quarter_piece" )
    , ( "pallet_2", "quarter_piece" )
    , ( "pallet_1", "quarter_piece" )
    , ( "pallet_1", "minute_piece" )
    , ( "quarter_rack", "quarter_piece" )
    , ( "minute_rack", "minute_piece" )
    , ( "release_lever", "winding_pinion" )
    , ( "quarter_rack", "quarter_snail" )
    , ( "minute_rack", "minute_snail" )
    , ( "minute_rack", "surprise" )
    , ( "hour_feeler", "hour_snail" )
    , ( "star_finger", "hour_star" )
    , ( "hook", "minute_piece" )
    , ( "hook", "flange" )
    , ( "hook", "quarter_piece" )
    , ( "isolation_lever", "selector" )
    , ( "latch", "hook" )
    , ( "latch", "quarter_piece" )
    , ( "pawl", "ratchet" )
    , ( "isolation_lever", "quarter_piece" )
    , ( "barrel_wheel", "wheel_1" )
    , ( "wheel_1", "wheel_2" )
    , ( "wheel_2", "governor" )
    ]
        ++ List.concatMap
            (\n ->
                let
                    s =
                        String.fromInt n
                in
                [ ( "spring_" ++ s, "hammer_" ++ s ), ( "return_spring_" ++ s, "hammer_" ++ s ) ]
            )
            (List.range 1 4)


expectedContact : String -> String -> Bool
expectedContact a b =
    List.member ( a, b ) contacts || List.member ( b, a ) contacts


{-| Pairs that overlap at an instant, one of them moving. `extra` is a pose laid over one part.
-}
clashes : State -> ( String, Pose ) -> List ( String, String )
clashes state ( faulted, extra ) =
    let
        poses =
            Dict.fromList (List.map (\( id, p ) -> ( String.dropLeft 7 id, p )) (Strike.pose state))

        shapes =
            Dict.toList partSlabs
                |> List.map
                    (\( id, s ) ->
                        let
                            own =
                                Dict.get id poses

                            pose =
                                Maybe.withDefault Model.still own

                            total =
                                if id == faulted then
                                    Model.compose extra pose

                                else
                                    pose
                        in
                        ( id, own /= Nothing, List.map (shape total) s )
                    )

        pairs list =
            case list of
                ( a, moves, sa ) :: rest ->
                    List.filterMap
                        (\( b, other, sb ) ->
                            if (moves || other) && not (expectedContact a b) && List.any (\x -> List.any (collide x) sb) sa then
                                Just ( a, b )

                            else
                                Nothing
                        )
                        rest
                        ++ pairs rest

                [] ->
                    []
    in
    pairs shapes


moments : Bool -> List Float
moments full =
    let
        length =
            Strike.duration (request 12 3 14 full)
    in
    [ 0.25, 0.5, 0.58, 0.8 ] ++ List.map (\i -> 1 + (length - 1) * toFloat i / 40) (List.range 0 40)


gap : State -> Int -> Float
gap state n =
    let
        shapesOf id =
            List.map (shape (partPose state ("strike_" ++ id))) (Dict.get id partSlabs |> Maybe.withDefault [])

        gongs =
            shapesOf ("gong_" ++ String.fromInt n)
    in
    shapesOf ("hammer_" ++ String.fromInt n)
        |> List.concatMap
            (\h ->
                gongs
                    |> List.filter (\g -> min g.z1 h.z1 - max g.z0 h.z0 > 0.005)
                    |> List.concatMap (\g -> List.map (\p -> nearest p g.sides) h.samples)
            )
        |> List.foldl min 1000


{-| Pallets against the toothed pieces, allowing the nib's half width into a ramp.
-}
deep : Float -> State -> List ( Int, String )
deep depth state =
    let
        shapesOf id =
            List.map (shape (partPose state ("strike_" ++ id))) (Dict.get id partSlabs |> Maybe.withDefault [])
    in
    [ ( 4, "hour_piece" ), ( 4, "quarter_piece" ), ( 3, "quarter_piece" ), ( 2, "quarter_piece" ), ( 1, "quarter_piece" ), ( 1, "minute_piece" ) ]
        |> List.filter
            (\( n, piece ) ->
                List.any
                    (\a ->
                        List.any
                            (\b -> min a.z1 b.z1 - max a.z0 b.z0 > 0.005 && (digs depth a b || digs depth b a))
                            (shapesOf piece)
                    )
                    (shapesOf ("pallet_" ++ String.fromInt n))
            )


suite : Test
suite =
    describe "Base.Strike"
        [ test "the beaks falling on the snail outlines read every minute of twelve hours" <|
            \_ ->
                List.range 0 719
                    |> List.filterMap
                        (\m ->
                            if read m == expected m then
                                Nothing

                            else
                                Just ( m, read m, expected m )
                        )
                    |> List.take 5
                    |> Expect.equal []
        , test "planted fault: a snail one step out of place is caught" <|
            \_ ->
                let
                    turn =
                        absolute (clock 200) "strike_minute_snail" + degrees 6
                in
                fall Racks.minuteFeeler [ ( Racks.minuteSnail, turn ) ] (List.range 0 14)
                    |> Expect.notEqual 5
        , test "a minute snail lagging at the quarter reads 14, and the surprise holds it at 0" <|
            \_ ->
                let
                    state =
                        clock (3 * 60 + 15)

                    lag =
                        degrees 5
                in
                ( minutesRead state lag 0, minutesRead state lag (degrees -6) )
                    |> Expect.equal ( 14, 0 )
        , test "12:59 strikes 12 hours, 12 quarter blows and 14 minutes, in Westminster order" <|
            \_ ->
                let
                    list =
                        Strike.blows (request 12 3 14 True)

                    of_ kind =
                        List.filter (\b -> b.kind == kind) list |> List.map .hammer
                in
                Expect.all
                    [ \_ -> Expect.equal (List.repeat 12 4) (of_ Hour)
                    , \_ -> Expect.equal [ 1, 3, 2, 4, 4, 2, 1, 3, 1, 2, 3, 4 ] (of_ Quarter)
                    , \_ -> Expect.equal (List.repeat 14 1) (of_ Minute)
                    , \_ -> Expect.equal (List.map .time list) (List.sort (List.map .time list))
                    , \_ -> Expect.within (Expect.Absolute 5) 25 (Strike.duration (request 12 3 14 True))
                    ]
                    ()
        , test "blow counts follow the fall for every time, full or hours only" <|
            \_ ->
                List.range 0 719
                    |> List.filter
                        (\m ->
                            let
                                ( h, q, mm ) =
                                    expected m

                                full =
                                    Strike.blows (request h q mm True)

                                hours =
                                    Strike.blows (request h q mm False)
                            in
                            ( count Hour full, count Quarter full, count Minute full )
                                /= ( h, 4 * q, mm )
                                || ( count Hour hours, List.length hours )
                                /= ( h, h )
                                || List.any (\b -> b.time > Strike.duration (request h q mm True)) full
                        )
                    |> Expect.equal []
        , test "blows are far enough apart for a hammer to come home" <|
            \_ ->
                let
                    times =
                        List.map .time (Strike.blows (request 12 3 14 True))
                in
                List.map2 (\a b -> b - a) times (List.drop 1 times)
                    |> List.filter (\d -> d < 0.3)
                    |> Expect.equal []
        , test "each hammer reaches its gong at its blow and rebounds off it" <|
            \_ ->
                Strike.blows (request 12 3 14 True)
                    |> List.filterMap
                        (\b ->
                            let
                                hit =
                                    gap (striking True b.time) b.hammer

                                after =
                                    gap (striking True (b.time + 0.15)) b.hammer
                            in
                            if hit < 0.02 && after > 0.08 then
                                Nothing

                            else
                                Just ( b.hammer, hit, after )
                        )
                    |> List.take 3
                    |> Expect.equal []
        , test "nothing collides through a full strike" <|
            \_ ->
                moments True
                    |> List.concatMap (\s -> List.map (Tuple.pair s) (clashes (striking True s) ( "", Model.still )))
                    |> List.take 8
                    |> Expect.equal []
        , test "nothing collides through an hours-only strike, and the quarter piece is held" <|
            \_ ->
                Expect.all
                    [ \_ ->
                        moments False
                            |> List.concatMap (\s -> List.map (Tuple.pair s) (clashes (striking False s) ( "", Model.still )))
                            |> List.take 8
                            |> Expect.equal []
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 0 (partPose (striking False 5) "strike_quarter_piece").angle
                    ]
                    ()
        , test "pallets ride their teeth without cutting into them" <|
            \_ ->
                Strike.blows (request 12 3 14 True)
                    |> List.concatMap (\b -> List.map (\d -> b.time - d) [ 0.25, 0.15, 0.08, 0.045, 0.01 ])
                    |> (++) (moments True)
                    |> List.concatMap (\t -> List.map (Tuple.pair t) (deep 0.08 (striking True t)))
                    |> List.take 6
                    |> Expect.equal []
        , test "planted fault: a rack pushed into the snail is caught" <|
            \_ ->
                clashes Model.rest ( "release_lever", Model.turn ( -6.02, -8.01 ) -0.6 )
                    |> List.isEmpty
                    |> Expect.equal False
        ]
