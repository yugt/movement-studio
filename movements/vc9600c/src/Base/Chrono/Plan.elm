module Base.Chrono.Plan exposing (..)

{-| Plan positions (millimetres, front frame) and the solids shared by the chronograph files. Everything is
drawn in the rest pose: chronograph at zero, split hand free.
-}

import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), Part, Pivot)


centre : Point
centre =
    ( 0, 0 )


{-| The two coupling wheels as measurements/architecture.py places them, the second one engaged.
-}
coupling : { first : Point, second : Point }
coupling =
    let
        middle =
            Tuple.second Layout.tourbillonAxis / 2

        reach =
            Gear.centreDistance Layout.chronoModule 100 38

        half =
            Gear.centreDistance Layout.chronoModule 38 38 / 2

        up =
            (reach * reach - half * half - middle * middle) / (2 * middle)

        side =
            sqrt (half * half - up * up)
    in
    { first = ( side, middle - up ), second = ( -side, middle + up ) }


{-| The clutch lever turns about the first coupling wheel and carries the second one out of mesh.
-}
clutchOpening : Float
clutchOpening =
    degrees 4


chronoColumn : Point
chronoColumn =
    ( -10.4, -7.7 )


splitColumn : Point
splitColumn =
    ( -8.3, 5.8 )


{-| A lever's beak on a column wheel: where it stands in the rest pose.
-}
type alias Beak =
    { part : String, column : Point, columns : Int, gap : Float, at : Point }



-- Levers on the column wheels


{-| A sprung lever with a beak on a column wheel. It turns about `pivot` between the angle that holds the beak
`out` on the columns and the one that drops it `in_` a gap; `probes` are points along the beak, in the rest pose.
-}
type alias Follower =
    { column : Point, columns : Int, gap : Float, pivot : Point, out : Float, in_ : Float, probes : List Point }


{-| Distance from `p` to the nearest pillar of a column wheel turned by `wheel` radians.
-}
pillarDistance : { a | column : Point, columns : Int, gap : Float } -> Float -> Point -> Float
pillarDistance c wheel ( x, y ) =
    let
        ( cx, cy ) =
            c.column

        r =
            distance c.column ( x, y )

        period =
            2 * pi / toFloat c.columns

        off =
            atan2 (y - cy) (x - cx) - wheel

        fromGap =
            off - period * toFloat (round (off / period))

        flank =
            degrees c.gap / 2 - abs fromGap
    in
    if flank <= 0 then
        max 0 (max (r - columnOuter) (columnInner - r))

    else
        let
            along =
                clamp columnInner columnOuter (r * cos flank)
        in
        sqrt ((r * cos flank - along) ^ 2 + (r * sin flank) ^ 2)


{-| How far the spring can drop the lever, from 0 (held out) to 1: as far in as its beak stands clear of the
pillars.
-}
drop : Follower -> Float -> Float
drop f wheel =
    let
        free u =
            List.all
                (\p -> pillarDistance f wheel (turned f.pivot (followerAngle f u) p) > beak.radius - 0.005)
                f.probes

        steps =
            20

        rise k =
            if k == 0 || free (toFloat k / steps) then
                k

            else
                rise (k - 1)

        between n low high =
            if n == 0 then
                low

            else if free ((low + high) / 2) then
                between (n - 1) ((low + high) / 2) high

            else
                between (n - 1) low ((low + high) / 2)

        top =
            rise steps
    in
    if top == steps then
        1

    else
        between 7 (toFloat top / steps) (toFloat (top + 1) / steps)


{-| The lever's angle when it has dropped by `u`.
-}
followerAngle : Follower -> Float -> Float
followerAngle f u =
    f.out + (f.in_ - f.out) * u


{-| Points of a beak, by their distance from the column axis when dropped.
-}
alongBeak : (Float -> Point) -> List Point
alongBeak at =
    List.map at [ 1.5, 1.65, 1.8, 2 ]


{-| A point of the clutch beak's line, given by where it stands with the clutch closed.
-}
clutchOpen : Float -> Point
clutchOpen d =
    turned coupling.first clutchOpening (polar chronoColumn d 320)


{-| Finger-driven wheel and idler between the centre and the counter wheel.
-}
counterTrain : { first : Point, second : Point }
counterTrain =
    { first = ( 1.2, 4.3 ), second = ( 0.09, 7.53 ) }


counterModule : Float
counterModule =
    0.095


polar : Point -> Float -> Float -> Point
polar at radius angle =
    Gear.pointAt at radius (degrees angle)


{-| `p` turned by `angle` radians about `pivot`.
-}
turned : Point -> Float -> Point -> Point
turned ( px, py ) angle ( x, y ) =
    ( px + (x - px) * cos angle - (y - py) * sin angle
    , py + (x - px) * sin angle + (y - py) * cos angle
    )


distance : Point -> Point -> Float
distance ( x, y ) ( u, v ) =
    sqrt ((u - x) ^ 2 + (v - y) ^ 2)



-- Hearts


heartRadius : { min : Float, max : Float }
heartRadius =
    { min = 0.55, max = 1.3 }


{-| Radius of a heart at `angle` radians from its notch.
-}
heartAt : Float -> Float
heartAt angle =
    let
        off =
            abs (atan2 (sin angle) (cos angle))
    in
    heartRadius.min + (heartRadius.max - heartRadius.min) * off / pi


heart : Point -> Float -> { z : Float, height : Float, bore : Float } -> Solid
heart at notch h =
    Gear.snail { at = at, z = h.z, height = h.height, radius = \a -> heartAt (a - notch), sectors = 1, bore = h.bore }


{-| How near the notch side a flat face, or a roller of radius `roller`, comes to the heart's axis.
-}
heartRest : Float -> Float
heartRest roller =
    List.range -200 200
        |> List.map (\i -> toFloat i * pi / 400)
        |> List.filterMap
            (\a ->
                let
                    r =
                        heartAt a

                    off =
                        r * sin a
                in
                if roller == 0 then
                    Just (r * cos a)

                else if abs off < roller then
                    Just (r * cos a + sqrt (roller * roller - off * off))

                else
                    Nothing
            )
        |> List.maximum
        |> Maybe.withDefault heartRadius.min



-- Solids


{-| A lever or spring through `points`, all of one width.
-}
strip : Float -> Float -> Float -> List Point -> Solid
strip z height width points =
    Gear.lever { path = List.map (\p -> ( p, width )) points, bores = [], z = z, height = height }


{-| The broad root of a lever arm, tapering from its pivot `part` of the way towards `to`.
-}
root : Float -> Float -> Float -> ( Float, Point ) -> Point -> Solid
root z height width ( share, ( x, y ) ) ( u, v ) =
    Gear.lever
        { path = [ ( ( x, y ), width ), ( ( x + share * (u - x), y + share * (v - y) ), 0.4 * width ) ]
        , bores = []
        , z = z
        , height = height
        }


{-| A flat lever: strips and bosses in one piece, bored on its pivot.
-}
body : { z : Float, height : Float, pivot : Point, bore : Float, boss : Float } -> List Solid -> Solid
body b pieces =
    Cut (Fuse (Gear.disc { at = b.pivot, z = b.z, height = b.height, radius = b.boss, bore = 0 } :: pieces))
        [ Gear.disc { at = b.pivot, z = b.z - 0.1, height = b.height + 0.2, radius = b.bore, bore = 0 } ]


{-| Column wheel seen from the back: pillars under a ratchet. Gaps are `gap` degrees wide, centred on multiples
of 360 / columns, so a beak at such an angle rests in a gap.
-}
columnWheel : { at : Point, columns : Int, gap : Float, teeth : Int, pillars : Float, ratchet : Float, top : Float, bore : Float } -> Solid
columnWheel c =
    let
        period =
            360 / toFloat c.columns

        pillar i =
            let
                from =
                    period * toFloat i + c.gap / 2

                to =
                    period * toFloat (i + 1) - c.gap / 2

                arc r a b =
                    List.map (\k -> polar c.at r (a + (b - a) * toFloat k / 6)) (List.range 0 6)
            in
            Prism
                { outline = arc columnOuter from to ++ arc columnInner to from
                , holes = []
                , zMin = c.pillars
                , height = c.ratchet - c.pillars + 0.02
                }
    in
    Gear.union
        (Gear.ratchet { at = c.at, z = c.ratchet, height = c.top - c.ratchet, teeth = c.teeth, tip = 2.07, root = 1.8, phase = 0, bore = c.bore }
            :: List.map pillar (List.range 0 (c.columns - 1))
        )


columnOuter : Float
columnOuter =
    1.75


columnInner : Float
columnInner =
    1.1


{-| Beak radius, and the distance of its centre from the column axis when held out and when dropped in.
-}
beak : { radius : Float, out : Float, dropped : Float }
beak =
    { radius = 0.15, out = columnOuter + 0.15, dropped = 1.5 }



-- Parts


part : String -> String -> Int -> Int -> Evidence -> String -> Solid -> Part
part id name color level evidence source solid =
    { id = id, name = name, group = "Base.Chrono", solid = solid, color = color, level = level, evidence = evidence, source = source }


inferred : String
inferred =
    "usual chronograph construction; place and shape chosen for this model"


{-| A shouldered screw holding a lever from the back: head under the lever's back face, end at z 3.15.
-}
screw : String -> String -> Int -> Point -> Float -> Part
screw id name level at face =
    part id name Finish.steel level Inferred inferred (Gear.screw { at = at, z = face, side = -1, head = 0.38, shank = 0.16, length = 3.15 - face, slot = 0.6 })


lowest : Float
lowest =
    1.8


highest : Float
highest =
    3.15


stud : String -> Point -> Float -> Int -> Float -> Pivot
stud id ( x, y ) z side radius =
    { id = id, x = x, y = y, z = z, side = side, radius = radius, jewel = False }


jewel : String -> Point -> Float -> Int -> Float -> Pivot
jewel id ( x, y ) z side radius =
    { id = id, x = x, y = y, z = z, side = side, radius = radius, jewel = True }
