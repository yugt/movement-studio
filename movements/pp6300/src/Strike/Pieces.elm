module Strike.Pieces exposing
    ( highStars
    , lowStars
    , middleStars
    , parts
    , pinBearing
    , pose
    , ratchetTurn
    , rockerPose
    )

{-| The strike arbor with the three pieces it gathers, and the three rockers
whose feelers let them fall.

Each piece is a sleeve loose on the arbor with a pinion of twelve and one or
more lifting stars. Its rocker's rack, a sector of a wheel of 120 or 132, turns it many
times as far as the rocker swings: one rack step is a twelfth of a turn of the piece, which the arbor then gives back, a lift at
a time.

-}

import Cad.Solid exposing (Solid(..))
import Kit exposing (Point, polar)
import Kit.Wheel
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import Strike.Follow as Follow
import Strike.Moment exposing (Moment)
import Strike.Shape exposing (arcPoints, centre, part, post, prism, strip, z)
import Strike.Snails as Snails exposing (Rocker)
import Strike.Stop as Stop
import Watch.Cycloid as Cycloid


inferred : String -> Part.Evidence
inferred =
    Part.inferred


{-| Bearing from the strike arbor of each hammer's lifting pin.
-}
pinBearing : { low : Float, middle : Float, high : Float }
pinBearing =
    { low = degrees 102, middle = degrees 115, high = degrees 245 }


starRoot : Float
starRoot =
    2


starTip : Float
starTip =
    2.7


{-| Lifting teeth, each a radial drop with a short ramp, at the twelfths of a
turn listed: tooth `j` drops `j + 1/2` twelfths past the pin.
-}
star : Float -> List Int -> List Point
star bearing teeth =
    List.range 0 11
        |> List.concatMap
            (\j ->
                let
                    e =
                        bearing + degrees (15 + 30 * toFloat j)
                in
                if List.member j teeth then
                    polar centre starRoot e
                        :: polar centre starTip e
                        :: polar centre starRoot (e + degrees 10)
                        :: arcPoints centre starRoot (e + degrees 16) (e + degrees 26) 1

                else
                    arcPoints centre starRoot e (e + degrees 24) 2
            )


all12 : List Int
all12 =
    List.range 0 11


hourStar : List Point
hourStar =
    star pinBearing.low all12


lowRow : List Point
lowRow =
    star pinBearing.low [ 1, 4, 7 ]


middleRow : List Point
middleRow =
    star pinBearing.middle [ 0, 3, 6 ]


highRow : List Point
highRow =
    star pinBearing.high [ 2, 5, 8 ]


minuteStar : List Point
minuteStar =
    star pinBearing.high all12


{-| What each hammer's pin meets, as the pieces stand.
-}
lowStars : Moment -> List (List Point)
lowStars m =
    [ turned m.hourPiece hourStar, turned m.quarterPiece lowRow ]


middleStars : Moment -> List (List Point)
middleStars m =
    [ turned m.quarterPiece middleRow ]


highStars : Moment -> List (List Point)
highStars m =
    [ turned m.quarterPiece highRow, turned m.minutePiece minuteStar ]


turned : Float -> List Point -> List Point
turned a =
    List.map (Follow.spin centre a)


{-| A pinion of twelve leaves for a rack of the given teeth.
-}
pinion : Int -> Float -> Float -> Float -> Solid
pinion mate bore low high =
    prism (z low high)
        (Cycloid.cadOutline (Cycloid.full 12) (Cycloid.full mate) (pinionModule * 6)
            |> List.map (Kit.add centre)
        )
        [ ( centre, bore ) ]


pinionModule : Float
pinionModule =
    0.15


sleeve : Float -> Float -> Float -> Float -> Solid
sleeve inner outer low high =
    Kit.tube centre (z low high) outer inner


staff : Float
staff =
    Layout.strikeLifter.staff


hourPiece : Solid
hourPiece =
    Kit.union
        [ prism (z 8.12 8.25) hourStar [ ( centre, staff ) ]
        , sleeve staff 0.56 8.12 9.14
        , pinion Snails.hourRocker.teeth 0.56 9.02 9.14
        ]


quarterPiece : Solid
quarterPiece =
    Kit.union
        [ prism (z 8.25 8.38) lowRow [ ( centre, 0.56 ) ]
        , prism (z 8.38 8.51) middleRow [ ( centre, 0.56 ) ]
        , prism (z 8.51 8.64) highRow [ ( centre, 0.56 ) ]
        , sleeve 0.56 0.62 8.25 9.02
        , pinion Snails.quarterRocker.teeth 0.62 8.9 9.02
        ]


minutePiece : Solid
minutePiece =
    Kit.union
        [ prism (z 8.64 8.77) minuteStar [ ( centre, 0.62 ) ]
        , pinion Snails.minuteRocker.teeth 0.62 8.77 8.9
        ]


{-| The ratchet of the release, on top of the arbor.
-}
ratchet : List Point
ratchet =
    Kit.Wheel.ratchet centre { teeth = 12, tip = 1.3, root = 1.05, turn = 0 }


ratchetTurn : Moment -> Float
ratchetTurn m =
    m.arbor * pi / 6


arbor : Solid
arbor =
    Kit.union
        [ Kit.arbor centre
            [ { radius = 0.25, from = 3.45, to = 3.9 }
            , { radius = staff, from = 3.9, to = Layout.strikeLifterWaist.z.low }
            , { radius = Layout.strikeLifterWaist.radius, from = Layout.strikeLifterWaist.z.low, to = Layout.strikeLifterWaist.z.high }
            , { radius = staff, from = Layout.strikeLifterWaist.z.high, to = 9.39 }
            ]
        , Kit.Wheel.wheel { bore = 0 } Layout.lifterPinion
        , Kit.Wheel.spoked { bore = 0, spokes = 5, hub = 0.9, arm = 0.4, rim = 0.45 } Layout.lifterWheel
        , prism (z 9.28 9.39) ratchet []
        ]


type alias Rack =
    { rocker : Rocker
    , level : Layout.Span
    }


minuteRack : Rack
minuteRack =
    Rack Snails.minuteRocker (z 8.77 8.9)


quarterRack : Rack
quarterRack =
    Rack Snails.quarterRocker (z 8.9 9.02)


hourRack : Rack
hourRack =
    Rack Snails.hourRocker (z 9.02 9.14)


{-| The toothed sector of a rack, meshing the pinion of its piece over all its
travel.
-}
sector : Rack -> Solid
sector r =
    let
        f =
            r.rocker.pivot

        line =
            Follow.angleOf centre f

        teethOf =
            r.rocker.teeth

        phase =
            Cycloid.meshPhase { line = line, phase = 0, n = 12, m = teethOf }

        radius =
            pinionModule * toFloat teethOf / 2

        toPinion =
            Follow.angleOf f centre

        travel =
            Snails.step r.rocker * toFloat r.rocker.steps

        from =
            toPinion - travel - degrees 8

        to =
            toPinion + degrees 8

        within p =
            let
                a =
                    Follow.angleOf f p - from
            in
            a - 2 * pi * toFloat (floor (a / (2 * pi))) <= to - from

        whole =
            Cycloid.cadOutline (Cycloid.full teethOf) (Cycloid.full 12) radius
                |> List.map (Kit.rotate phase >> Kit.add f)

        -- Start the outline outside the sector, so that what is kept is in one run.
        ( inside, rest ) =
            splitWhere (not << within) whole

        teeth =
            List.filter within (rest ++ inside)
    in
    prism r.level (teeth ++ List.reverse (arcPoints f (radius - 0.7) from to 16)) []


splitWhere : (a -> Bool) -> List a -> ( List a, List a )
splitWhere found list =
    let
        go seen rest =
            case rest of
                first :: others ->
                    if found first then
                        ( List.reverse seen, rest )

                    else
                        go (first :: seen) others

                [] ->
                    ( List.reverse seen, [] )
    in
    go [] list


{-| From the pivot boss to the sector, on the bearing that sweeps clear of the
posts.
-}
rackArm : Rack -> Solid
rackArm r =
    let
        f =
            r.rocker.pivot

        radius =
            pinionModule * toFloat r.rocker.teeth / 2
    in
    strip r.level [ ( f, 0.4 ), ( polar f (radius - 0.5) r.rocker.rackArm, 0.22 ) ]


{-| The feeler: a curved beak along the circle its tip runs on, and a spoke back
to the pivot from where it has left the snail.
-}
beak : Rocker -> Layout.Span -> Float -> Solid
beak r level margin =
    let
        start =
            Follow.angleOf r.pivot (Snails.tip r 0)

        back =
            start - Snails.step r * toFloat r.steps - margin

        inner =
            r.arm + 0.006

        samples =
            24

        angles =
            List.map (\i -> start + (back - start) * toFloat i / toFloat samples) (List.range 0 samples)

        width a =
            0.04 + 0.23 * min 1 ((start - a) / degrees 30)

        outline =
            List.map (polar r.pivot inner) angles
                ++ List.reverse (List.map (\a -> polar r.pivot (inner + width a) a) (List.drop 1 angles))
    in
    Kit.union
        [ prism level outline []
        , strip level [ ( polar r.pivot (inner + 0.14) (back + 0.04), 0.13 ), ( r.pivot, 0.3 ) ]
        ]


{-| A rocker in one piece: beak at the snail's level, rack at the pinion's, on
one sleeve.
-}
rocker : Rack -> { beak : Layout.Span, margin : Float, inner : Float, outer : Float } -> Solid
rocker r o =
    let
        boss =
            z (min o.beak.low r.level.low) (max o.beak.high r.level.high)
    in
    Cut
        (Kit.union
            [ beak r.rocker o.beak o.margin
            , sector r
            , rackArm r
            , Kit.disc r.rocker.pivot boss o.outer
            ]
        )
        (Kit.drill boss [ ( r.rocker.pivot, o.inner ) ])


minuteRockerSolid : Solid
minuteRockerSolid =
    rocker minuteRack { beak = z 8.14 8.46, margin = degrees 10, inner = 0.3, outer = 0.5 }


quarterRockerSolid : Solid
quarterRockerSolid =
    rocker quarterRack { beak = z 8.48 8.74, margin = degrees 10, inner = 0.3, outer = 0.5 }


hourRockerSolid : Solid
hourRockerSolid =
    Kit.union
        [ rocker hourRack { beak = z 9.16 9.27, margin = degrees 9, inner = 0.3, outer = 0.5 }
        , strip hourRack.level [ ( polar Snails.hourRocker.pivot 0.55 (Follow.angleOf Snails.hourRocker.pivot Stop.pin35), 0.18 ), ( Stop.pin35, 0.2 ) ]
        , Kit.disc Stop.pin35 (z 8.3 9.03) 0.16
        ]


{-| The two lower rockers run on posts that just fill their bores.
-}
postRadius : Float
postRadius =
    0.275


hourPost : Solid
hourPost =
    post Snails.hourRocker.pivot (z 8.1 9.27) 0.3


minutePost : Solid
minutePost =
    let
        ( x, y ) =
            Snails.minuteRocker.pivot
    in
    -- The post stands over the recess of the going train's intermediate wheel,
    -- on a foot that reaches the plate beyond it.
    Kit.union
        [ post ( x, y ) (z 8.1 9.04) postRadius
        , strip (z 8.1 8.13) [ ( ( x, y ), 0.26 ), ( ( x + 0.75, y + 0.28 ), 0.3 ) ]
        ]


quarterPost : Solid
quarterPost =
    post Snails.quarterRocker.pivot (z 8.1 9.04) postRadius


rockerPose : Rocker -> Float -> Pose
rockerPose r piece =
    -- External mesh of the rack with its pinion of twelve.
    Pose.turn r.pivot (-piece * 12 / toFloat r.teeth)


piecePart : String -> String -> Finish -> Part.Evidence -> Solid -> Part
piecePart id name finish evidence solid =
    part id name finish evidence solid |> Part.on Layout.strikeLifter.id


parts : List Part
parts =
    [ piecePart "strike-hour-piece" "Hour piece: twelve lifting teeth and pinion" Steel (inferred "rack steps gathered a lift at a time; the patent shows a pinion on the strike arbor") hourPiece
    , piecePart "strike-quarter-piece" "Quarter piece: high, low and middle lifting teeth" Steel (inferred "three rows of three teeth, one for each hammer") quarterPiece
    , piecePart "strike-minute-piece" "Minute piece" Steel (inferred "fourteen lifts at most") minutePiece
    , part "strike-hour-rocker" "Hour rocker with feeler and rack" Steel (Strike.Shape.patent "hour rocker 26: feeler 28, rack 32 on the strike arbor's pinion") hourRockerSolid
    , part "strike-quarter-rocker" "Quarter rocker" Steel (inferred "its feeler on the quarter snail; not drawn in the patent") quarterRockerSolid
    , part "strike-minute-rocker" "Minute rocker" Steel (inferred "its feeler on the minute snail; not drawn in the patent") minuteRockerSolid
    , part "strike-hour-rocker-post" "Hour rocker post" Steel (inferred "") hourPost
    , part "strike-minute-rocker-post" "Minute rocker post" Steel (inferred "") minutePost
    , part "strike-quarter-rocker-post" "Quarter rocker post" Steel (inferred "") quarterPost
    , piecePart "strike-arbor" "Strike arbor, pinion, first wheel and release ratchet" Steel (Strike.Shape.patent "strike arbor 7 with release ratchet 6; teeth and sizes are ours") arbor
    ]


pose : Moment -> List ( String, Pose )
pose m =
    let
        piece id a =
            ( id, Pose.turn centre a )
    in
    [ piece "strike-hour-piece" m.hourPiece
    , piece "strike-quarter-piece" m.quarterPiece
    , piece "strike-minute-piece" m.minutePiece
    , ( "strike-hour-rocker", rockerPose Snails.hourRocker m.hourPiece )
    , ( "strike-quarter-rocker", rockerPose Snails.quarterRocker m.quarterPiece )
    , ( "strike-minute-rocker", rockerPose Snails.minuteRocker m.minutePiece )
    , piece "strike-arbor" (ratchetTurn m)
    ]
