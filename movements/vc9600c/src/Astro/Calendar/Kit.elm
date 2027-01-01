module Astro.Calendar.Kit exposing (..)

{-| Places, levels and the small builders the calendar's files share. Places and levels are inferred unless a dial
measurement is named; millimetres, angles counter-clockwise from +x.
-}

import Astro.Calendar.Follower as Follower
import Astro.Calendar.Program as Program
import Cad.Solid exposing (Solid(..))
import Exterior.Discs as Discs exposing (Disc)
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)


type alias Unit =
    { parts : List Part, poses : State -> List ( String, Pose ), pivots : List Pivot, wheels : List Wheel, meshes : List Mesh }


join : List Unit -> Unit
join units =
    { parts = List.concatMap .parts units
    , poses = \s -> List.concatMap (\u -> u.poses s) units
    , pivots = List.concatMap .pivots units
    , wheels = List.concatMap .wheels units
    , meshes = List.concatMap .meshes units
    }


empty : Unit
empty =
    join []



-- Places


calendar : Point
calendar =
    Layout.calendarAxis


day : Point
day =
    discAxis "day"


month : Point
month =
    discAxis "month"


yearAxis : Point
yearAxis =
    discAxis "year-1"


weekdayAxis : Point
weekdayAxis =
    discAxis "weekday"


leapAxis : Point
leapAxis =
    discAxis "leap"


moon : Point
moon =
    Layout.moonAxis


cam : Point
cam =
    ( 2.71, 7.01 )


leverPivot : Point
leverPivot =
    ( -0.3, 4.55 )


midnight : Point
midnight =
    ( -5.9, 3.54 )


idlerAxis : Point
idlerAxis =
    ( -3.54, 3.54 )


{-| The arbor of the leap disc's drive wheel, outside the month disc.
-}
leapDrive : Point
leapDrive =
    Gear.pointAt leapAxis 3.02 (degrees -60)


{-| The same for the weekday disc, outside the day disc.
-}
weekdayDrive : Point
weekdayDrive =
    Gear.pointAt weekdayAxis 3.225 (degrees 220)


{-| A point at `a` from `p` and `b` from `q`; `side` 1 is left of p -> q.
-}
between : Point -> Float -> Point -> Float -> Float -> Point
between ( px, py ) a ( qx, qy ) b side =
    let
        d =
            distance ( px, py ) ( qx, qy )

        along =
            (a * a - b * b + d * d) / (2 * d)

        across =
            sqrt (max 0 (a * a - along * along)) * side

        ( ux, uy ) =
            ( (qx - px) / d, (qy - py) / d )
    in
    ( px + along * ux - across * uy, py + along * uy + across * ux )


distance : Point -> Point -> Float
distance ( a, b ) ( c, d ) =
    sqrt ((a - c) ^ 2 + (b - d) ^ 2)


bearing : Point -> Point -> Float
bearing ( a, b ) ( c, d ) =
    atan2 (d - b) (c - a)



-- Time


{-| Arbors carry their journals from here, inside the module plate.
-}
foot : Float
foot =
    8.45


{-| Front end of an arbor that runs in a bridge.
-}
head : Float
head =
    10.17


dayNumber : State -> Int
dayNumber s =
    floor s.civil


{-| Stars move during the last minute before midnight: 0 before it, 1 at midnight.
-}
progress : State -> Float
progress s =
    clamp 0 1 ((s.civil - toFloat (floor s.civil) - 1) * 1440 + 1)


{-| Steps of a star of `count` points standing at `position n` on day `n`.
-}
stepped : Int -> (Int -> Int) -> State -> Float
stepped count position s =
    let
        n =
            dayNumber s

        now =
            position n
    in
    toFloat now + progress s * toFloat (modBy count (position (n + 1) - now))


{-| Turn since the rest pose of a stepped star; `direction` is -1 for clockwise seen from the front.
-}
starTurn : Float -> Int -> (Int -> Int) -> State -> Float
starTurn direction count position s =
    direction * 2 * pi / toFloat count * (stepped count position s - stepped count position Model.rest)


{-| Days since the rest pose, for the gears that run all the time.
-}
elapsed : State -> Float
elapsed s =
    s.civil - Model.rest.civil



-- Parts


part : String -> String -> Int -> Float -> Solid -> Part
part id name color z solid =
    { id = "astro.cal-" ++ id
    , name = name
    , group = "Astro.Calendar"
    , solid = solid
    , color = color
    , level = round (10 * z)
    , evidence = Inferred
    , source = "inferred: no patent or picture shows the calendar's inside"
    }


union : List Solid -> Solid
union =
    Gear.union


thick : Float
thick =
    0.1


{-| Turned arbor from (z, radius) up to the next entry; the last entry gives the top.
-}
shaft : Point -> List ( Float, Float ) -> Solid
shaft at steps =
    case steps of
        ( z, _ ) :: _ ->
            Gear.arbor at z (List.map2 (\( a, r ) ( b, _ ) -> ( b - a, r )) steps (List.drop 1 steps))

        [] ->
            union []


tube : Point -> Float -> Float -> Float -> Float -> Solid
tube at from to radius bore =
    Gear.disc { at = at, z = from, height = to - from, radius = radius, bore = bore }


studBore : Float
studBore =
    0.08


{-| A fixed stud in the module plate, for a wheel that a disc or ring covers.
-}
stud : Point -> Float -> Solid
stud at top =
    tube at foot top studBore 0


{-| The disc `astro.disc-<name>` as Exterior.Discs lays it out.
-}
discSpec : String -> Disc
discSpec name =
    Discs.discs
        |> List.filter (\d -> d.id == "astro.disc-" ++ name)
        |> List.head
        |> Maybe.withDefault (Disc "" 0 0 0 0 0 0 0 0 (always 0))


discPart : String -> String -> Int -> Solid -> Part
discPart name label color solid =
    { id = "astro.disc-" ++ name
    , name = label
    , group = "Astro.Calendar"
    , solid = solid
    , color = color
    , level = round (10 * (discSpec name).z)
    , evidence = Inferred
    , source = "axis and size from Exterior.Discs; window from a press picture"
    }


{-| The plain ring of a disc.
-}
discRing : String -> Solid
discRing name =
    let
        d =
            discSpec name
    in
    Gear.disc { at = ( d.x, d.y ), z = d.z, height = d.height, radius = d.outer, bore = d.inner }


discAxis : String -> Point
discAxis name =
    ( (discSpec name).x, (discSpec name).y )


{-| A single driving tooth on an arbor, reaching `reach` from the axis towards `angle`.
-}
finger : Point -> Float -> Float -> Float -> Float -> Solid
finger at z reach angle bore =
    Gear.lever
        { path = [ ( at, max 0.5 (2.6 * bore) ), ( Gear.pointAt at (reach - 0.07) angle, 0.14 ) ]
        , bores = [ ( at, bore ) ]
        , z = z
        , height = thick
        }


pivot : String -> Point -> Float -> Int -> Float -> Bool -> Pivot
pivot id ( x, y ) z side radius jewel =
    { id = "astro.cal-" ++ id, x = x, y = y, z = z, side = side, radius = radius, jewel = jewel }


{-| Both ends of an arbor: the back one always, the front one in a bridge.
-}
pivotPair : String -> Point -> Float -> List Pivot
pivotPair id at radius =
    [ pivot (id ++ "-back") at foot -1 radius True, pivot (id ++ "-front") at head 1 radius True ]


gear : String -> String -> Point -> Int -> Float -> Float -> Wheel
gear id arbor ( x, y ) teeth module_ z =
    { id = "astro.cal-" ++ id, arbor = "astro.cal-" ++ arbor, x = x, y = y, teeth = teeth, module_ = module_, z = z, height = thick }


mesh : String -> String -> Mesh
mesh a b =
    ( "astro.cal-" ++ a, "astro.cal-" ++ b )


wheelSolid : Point -> Float -> Int -> Float -> Float -> Float -> Solid
wheelSolid at z teeth module_ phase bore =
    Gear.wheel { at = at, z = z, height = thick, teeth = teeth, module_ = module_, phase = phase, bore = bore, arms = 5 }


turning : String -> Point -> Float -> ( String, Pose )
turning id at angle =
    ( "astro.cal-" ++ id, Model.turn at angle )



-- Stars, and the jumpers and clicks that work in them


{-| `outline` is as modelled, `turn` the angle since then.
-}
type alias Star =
    { axis : Point, outline : List Point, turn : State -> Float }


turned : Star -> State -> List Point
turned star s =
    List.map (Follower.rotate star.axis (star.turn s)) star.outline


{-| Corners of `Gear.star`.
-}
starOutline : Point -> Int -> Float -> Float -> Float -> List Point
starOutline at points tip root phase =
    List.map
        (\i ->
            Gear.pointAt at
                (if modBy 2 i == 0 then
                    tip

                 else
                    root
                )
                (phase + pi * toFloat i / toFloat points)
        )
        (List.range 0 (2 * points - 1))


{-| Where a nose of radius `rho` rests in a gap of the star, on the ray at `angle`.
-}
seat : Star -> Float -> Float -> Point
seat star angle rho =
    let
        free r =
            Follower.clearance star.outline ( Gear.pointAt star.axis r angle, rho ) >= 0

        bisect low high n =
            if n == 0 then
                high

            else if free ((low + high) / 2) then
                bisect low ((low + high) / 2) (n - 1)

            else
                bisect ((low + high) / 2) high (n - 1)
    in
    Gear.pointAt star.axis (bisect 0.2 6 16) angle


{-| Which way a lever on `pivot` swings to move `nose` away from `axis`.
-}
outward : Point -> Point -> Point -> Float
outward ( qx, qy ) ( nx, ny ) ( ax, ay ) =
    if -(ny - qy) * (nx - ax) + (nx - qx) * (ny - ay) >= 0 then
        1

    else
        -1


{-| A jumper with its spring and their two screws. `angle` is where its nose sits on the star, `arm` the distance
from nose to pivot along the tangent (negative for the other side), `z` the level. Where there is no room for a second
screw, `spring = False`: the jumper is then a spring itself, thin enough to flex at its screw.
-}
jumper : { name : String, label : String, star : Star, angle : Float, rho : Float, arm : Float, z : Float, spring : Bool } -> Unit
jumper j =
    let
        nose =
            seat j.star j.angle j.rho

        ( ox, oy ) =
            ( cos j.angle, sin j.angle )

        ( tx, ty ) =
            ( -oy, ox )

        move ( x, y ) out along =
            ( x + ox * out + tx * along, y + oy * out + ty * along )

        elbow =
            beakElbow j.star nose

        q =
            Gear.pointAt elbow j.arm (j.angle + pi / 2)

        sign =
            outward q nose j.star.axis

        contact =
            Gear.pointAt elbow 0.155 j.angle

        anchor =
            move contact 0.36 (0.9 * j.arm)

        swing s =
            Follower.lift { pivot = q, sign = sign, noses = [ ( nose, j.rho ) ] } (turned j.star s)

        id suffix =
            j.name ++ suffix

        screw suffix label at =
            part (id suffix)
                label
                Finish.blued
                (j.z + 0.2)
                (Gear.screw { at = at, z = j.z + thick, side = 1, head = 0.18, shank = 0.08, length = j.z + thick - foot, slot = j.angle })

        springParts =
            [ part (id "-spring")
                (j.label ++ " jumper spring")
                Finish.steel
                j.z
                (Gear.lever { path = [ ( anchor, 0.3 ), ( contact, 0.08 ) ], bores = [ ( anchor, 0.08 ) ], z = j.z, height = thick })
            , screw "-spring-screw" (j.label ++ " jumper spring screw") anchor
            ]
    in
    { parts =
        part (id "-jumper")
            (j.label ++ " jumper")
            Finish.steel
            j.z
            (Gear.lever { path = [ ( q, 0.34 ), ( elbow, 0.2 ), ( nose, 2 * j.rho ) ], bores = [ ( q, 0.08 ) ], z = j.z, height = thick })
            :: screw "-jumper-screw" (j.label ++ " jumper screw") q
            :: (if j.spring then
                    springParts

                else
                    []
               )
    , poses =
        \s ->
            let
                a =
                    swing s

                -- the spring's end follows the elbow outwards
                ( ex, ey ) =
                    Follower.rotate q a elbow

                flexed =
                    ((ex - Tuple.first elbow) * ox + (ey - Tuple.second elbow) * oy)
                        / ((Tuple.second anchor - Tuple.second contact) * ox + (Tuple.first contact - Tuple.first anchor) * oy)
            in
            turning (j.name ++ "-jumper") q a
                :: (if j.spring then
                        [ turning (j.name ++ "-spring") anchor flexed ]

                    else
                        []
                   )
    , pivots =
        pivot (id "-jumper") q foot -1 0.08 False
            :: (if j.spring then
                    [ pivot (id "-spring") anchor foot -1 0.08 False ]

                else
                    []
               )
    , wheels = []
    , meshes = []
    }


{-| A nose hangs on a short beak, radially outside it, so that the arm passes over the teeth beside its gap.
-}
beakElbow : Star -> Point -> Point
beakElbow star nose =
    let
        tip =
            star.outline |> List.map (distance star.axis) |> List.maximum |> Maybe.withDefault 0
    in
    Gear.pointAt star.axis (tip + 0.18) (bearing star.axis nose)


{-| Day number to weekday, month and so on, for the fingers.
-}
restDay : Int
restDay =
    dayNumber Model.rest
