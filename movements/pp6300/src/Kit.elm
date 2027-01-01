module Kit exposing
    ( Point
    , add
    , arbor
    , circle
    , disc
    , drill
    , facing
    , jewel
    , plate
    , polar
    , prism
    , revolve
    , rotate
    , screw
    , span
    , tube
    , union
    )

{-| Shapes every module needs, as exact solids. Points are millimetres,
counter-clockwise outlines unless a function says otherwise; heights are
`Layout.Span`s.
-}

import Cad.Solid exposing (Solid(..))
import Layout exposing (Span)
import Pose exposing (Pose)


type alias Point =
    ( Float, Float )


span : Float -> Float -> Span
span =
    Layout.Span


add : Point -> Point -> Point
add ( a, b ) ( x, y ) =
    ( a + x, b + y )


polar : Point -> Float -> Float -> Point
polar ( x, y ) r angle =
    ( x + r * cos angle, y + r * sin angle )


rotate : Float -> Point -> Point
rotate a ( x, y ) =
    ( x * cos a - y * sin a, x * sin a + y * cos a )


{-| A polygon of `n` corners on a circle.
-}
circle : Point -> Float -> Int -> List Point
circle centre r n =
    List.map (\i -> polar centre r (2 * pi * toFloat i / toFloat n)) (List.range 0 (n - 1))


disc : Point -> Span -> Float -> Solid
disc centre z radius =
    tube centre z radius 0


tube : Point -> Span -> Float -> Float -> Solid
tube ( x, y ) z radius bore =
    Cylinder { x = x, y = y, zMin = z.low, height = z.high - z.low, radius = radius, bore = bore }


{-| An outline extruded, with polygon windows and exact round holes. The windows
and holes must lie inside the outline and clear of one another.
-}
prism : Span -> { outline : List Point, windows : List (List Point), holes : List ( Point, Float ) } -> Solid
prism z o =
    Profile
        { loops = List.map (List.map List.singleton) (o.outline :: o.windows)
        , bores = o.holes
        , zMin = z.low
        , height = z.high - z.low
        , bevel = 0
        }


{-| A round plate with holes.
-}
plate : Span -> Point -> Float -> List ( Point, Float ) -> Solid
plate z centre radius holes =
    Cut (disc centre z radius) (drill z holes)


{-| Cylinders that go through a span, to cut from something.
-}
drill : Span -> List ( Point, Float ) -> List Solid
drill z holes =
    List.map (\( at, r ) -> disc at (span (z.low - 0.1) (z.high + 0.1)) r) holes


{-| One body out of overlapping or touching solids.
-}
union : List Solid -> Solid
union items =
    case items of
        [ one ] ->
            one

        _ ->
            Cut (Fuse items) []


{-| A profile of `( radius, z )` turned about the vertical axis through a point.
-}
revolve : Point -> List ( Float, Float ) -> Solid
revolve ( x, y ) profile =
    Revolve { x = x, y = y, z = 0, profile = profile }


{-| A staff with its shoulders and pivots: sections from the lowest up, each
starting where the one before ends.
-}
arbor : Point -> List { radius : Float, from : Float, to : Float } -> Solid
arbor centre sections =
    let
        low =
            List.head sections |> Maybe.map .from |> Maybe.withDefault 0

        high =
            List.reverse sections |> List.head |> Maybe.map .to |> Maybe.withDefault 0
    in
    revolve centre
        (( 0, low )
            :: List.concatMap (\s -> [ ( s.radius, s.from ), ( s.radius, s.to ) ]) sections
            ++ [ ( 0, high ) ]
        )


{-| A pierced jewel with chamfered edges, set in the span.
-}
jewel : { radius : Float, hole : Float, z : Span } -> Solid
jewel o =
    let
        c =
            min 0.06 (0.25 * (o.radius - o.hole))
    in
    revolve ( 0, 0 )
        [ ( o.hole, o.z.low )
        , ( o.radius - c, o.z.low )
        , ( o.radius, o.z.low + c )
        , ( o.radius, o.z.high - c )
        , ( o.radius - c, o.z.high )
        , ( o.hole + c, o.z.high )
        , ( o.hole, o.z.high - c )
        ]


{-| A slotted screw at the origin: the head stands from z = 0, the shank hangs
below. Place it with `Part.at`, so that equal screws share one solid.
-}
screw : { head : Float, headHeight : Float, shank : Float, length : Float } -> Solid
screw o =
    let
        c =
            0.15 * o.headHeight

        width =
            0.22 * o.head

        floor =
            0.55 * o.headHeight
    in
    Cut
        (revolve ( 0, 0 )
            [ ( 0, -o.length )
            , ( o.shank, -o.length )
            , ( o.shank, 0 )
            , ( o.head, 0 )
            , ( o.head, o.headHeight - c )
            , ( o.head - c, o.headHeight )
            , ( 0, o.headHeight )
            ]
        )
        [ prism (span floor (o.headHeight + 0.1))
            { outline =
                [ ( -1.2 * o.head, -width / 2 ), ( 1.2 * o.head, -width / 2 ), ( 1.2 * o.head, width / 2 ), ( -1.2 * o.head, width / 2 ) ]
            , windows = []
            , holes = []
            }
        ]


{-| The pose of a part built head up at the origin: put it at a point, turned
about z, facing the time side or the calendar side.
-}
facing : { up : Bool, turn : Float } -> ( Float, Float, Float ) -> Pose
facing o ( x, y, z ) =
    Pose.turn ( 0, 0 ) o.turn
        |> Pose.andThen
            (if o.up then
                Pose.still

             else
                Pose.turnAbout ( 0, 0, 0 ) ( 1, 0, 0 ) pi
            )
        |> Pose.andThen (Pose.move x y z)
