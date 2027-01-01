module Calendar.Parts exposing
    ( Click
    , Jumper
    , Spring
    , click
    , clickPose
    , jumper
    , jumperParts
    , jumperPoses
    , jumperStuds
    , plateLow
    , spring
    , springAt
    , springPose
    , springStud
    , stud
    , tangent
    )

{-| The small things every mechanism of the module needs: studs in the
module's plate, sprung jumpers and pawls, and wire springs.
-}

import Cad.Solid exposing (Solid(..))
import Calendar.Motion as Motion
import Calendar.Plan as Plan exposing (Point, add, dir, near, polar, sub)
import Kit
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)


{-| The calendar face of the module's plate, where the studs end.
-}
plateLow : Float
plateLow =
    2.85


{-| A screwed stud hanging from the plate, its flat head at `from`.
-}
stud : Point -> { radius : Float, head : Float, from : Float } -> Solid
stud c o =
    Kit.revolve (Plan.at c)
        [ ( 0, o.from - 0.018 )
        , ( o.head, o.from - 0.018 )
        , ( o.head, o.from )
        , ( o.radius, o.from )
        , ( o.radius, plateLow )
        , ( 0, plateLow )
        ]


{-| The turn about `anchor` that keeps `end` at `reach` from `pin`.
-}
tangent : { anchor : Point, end : Point, reach : Float } -> Point -> Float
tangent o pin =
    let
        arm =
            near o.anchor o.end

        span =
            near o.anchor pin

        half =
            acos (clamp -1 1 ((arm * arm + span * span - o.reach * o.reach) / (2 * arm * span)))

        base =
            dir o.anchor o.end

        wrap a =
            a - 2 * pi * toFloat (round (a / (2 * pi)))

        one =
            wrap (dir o.anchor pin + half - base)

        two =
            wrap (dir o.anchor pin - half - base)
    in
    if abs one < abs two then
        one

    else
        two


{-| A wire spring from a stud to a pin of a lever, lying along the side of the
lever's arm: `flank` is 1 for the left of the line from pivot to pin, -1 for
the right.
-}
type alias Spring =
    { pivot : Point, pin : Point, pinRadius : Float, flank : Float, level : Int }


wireRadius : Float
wireRadius =
    0.055


side : Spring -> Float
side o =
    dir o.pivot o.pin + o.flank * pi / 2


reach : Spring -> Float
reach o =
    o.pinRadius + wireRadius + 0.055


anchor : Spring -> Point
anchor o =
    polar (polar o.pin -0.9 (dir o.pivot o.pin)) 1.5 (side o)


end : Spring -> Point
end o =
    polar o.pin (reach o) (side o)


{-| The wire comes to its pin from the side and behind, so that only its tip
is near the arm.
-}
spring : Spring -> Solid
spring o =
    let
        z =
            ((Plan.level o.level).low + (Plan.level o.level).high) / 2

        from =
            anchor o

        before =
            polar (polar (end o) -0.45 (dir o.pivot o.pin)) 0.8 (side o)

        middle =
            polar (polar from 0.55 (dir from before)) 0.2 (side o)
    in
    Plan.wire z [ polar from (0.18 + wireRadius + 0.02) (dir from middle), middle, before, end o ]


springPose : Spring -> Point -> Pose
springPose o pin =
    Plan.turn (anchor o) (tangent { anchor = anchor o, end = end o, reach = reach o } pin)


springStud : Spring -> Solid
springStud o =
    stud (anchor o) { radius = 0.18, head = 0.28, from = (Plan.level o.level).low }


springAt : Spring -> Point
springAt =
    anchor



-- Jumpers


{-| A sprung beak that rides a star: the star's centre, the radius and the
direction from it at which the beak sits, the length of the jumper and the
side its pivot lies on.
-}
type alias Jumper =
    { id : String
    , name : String
    , star : Point
    , radius : Float
    , at : Float
    , arm : Float
    , side : Float
    , level : Int
    }


nose : Jumper -> Point
nose j =
    polar j.star j.radius j.at


pivot : Jumper -> Point
pivot j =
    polar (nose j) j.arm (j.at + j.side * pi / 2)


beak : Float
beak =
    0.2


elbow : Jumper -> Point
elbow j =
    polar j.star (j.radius + 1) (j.at + j.side * 0.6 / j.radius)


springOf : Jumper -> Spring
springOf j =
    let
        p =
            pivot j

        pin =
            polar p (near p (elbow j) * 0.75) (dir p (elbow j))

        -- the spring lies on the side away from the star
        flank =
            if sin (dir p j.star - dir p pin) > 0 then
                -1

            else
                1
    in
    { pivot = p, pin = pin, pinRadius = 0.2, flank = flank, level = j.level }


body : Jumper -> Solid
body j =
    let
        p =
            pivot j

        s =
            springOf j
    in
    Plan.bar (Plan.level j.level)
        { path = [ ( p, 0.18 ), ( elbow j, 0.13 ), ( nose j, 0.1 ) ]
        , bosses = [ ( p, 0.34 ), ( nose j, beak ), ( s.pin, s.pinRadius ) ]
        , holes = [ ( p, 0.16 ) ]
        }


{-| The jumper's turn with its star's outline (sampled, as it stands).
-}
jumper : Jumper -> List Point -> Float
jumper j outline =
    let
        p =
            pivot j

        rest =
            dir p (nose j)

        -- the sense that takes the beak towards the star
        sense =
            if near (polar p j.arm (rest + 0.01)) j.star < near (nose j) j.star then
                1

            else
                -1

        to =
            Plan.followAll { pivot = p, rounds = rounds, from = rest - sense * 0.5, sense = sense } (Plan.samples outline)

        rounds =
            { arm = j.arm, off = 0, radius = beak }
                :: List.map
                    (\( t, r ) ->
                        let
                            q =
                                add (nose j) (Plan.sub (elbow j) (nose j) |> (\( x, y ) -> ( x * t, y * t )))
                        in
                        { arm = near p q, off = dir p q - rest, radius = r }
                    )
                    [ ( 0.25, 0.108 ), ( 0.5, 0.115 ), ( 0.75, 0.123 ), ( 1, 0.13 ) ]
    in
    to - rest


jumperParts : Part.Evidence -> Jumper -> List Part
jumperParts evidence j =
    let
        s =
            springOf j

        new id name finish solid =
            Part.new { id = j.id ++ id, name = j.name ++ name, finish = finish, evidence = evidence } solid

        held p radius head =
            if j.level >= 50 then
                Kit.revolve (Plan.at p)
                    [ ( 0, 8.1 )
                    , ( radius, 8.1 )
                    , ( radius, (Plan.level j.level).high )
                    , ( head, (Plan.level j.level).high )
                    , ( head, (Plan.level j.level).high + 0.018 )
                    , ( 0, (Plan.level j.level).high + 0.018 )
                    ]

            else
                stud p { radius = radius, head = head, from = (Plan.level j.level).low }
    in
    [ new "" " jumper" Steel (body j)
    , new "-stud" " jumper screw" Steel (held (pivot j) 0.16 0.32)
    , new "-spring" " jumper spring" Steel (spring s)
    , new "-spring-stud" " jumper spring stud" Steel (held (springAt s) 0.18 0.28)
    ]


jumperStuds : Jumper -> List ( Point, Float )
jumperStuds j =
    if j.level >= 50 then
        []

    else
        [ ( pivot j, 0.16 ), ( springAt (springOf j), 0.18 ) ]


jumperPoses : Jumper -> List Point -> List ( String, Pose )
jumperPoses j outline =
    let
        turn =
            jumper j outline

        p =
            pivot j

        s =
            springOf j
    in
    [ ( j.id, Plan.turn p turn )
    , ( j.id ++ "-spring", springPose s (Plan.rotateAbout p turn s.pin) )
    ]



-- Pawls


{-| A pawl on a lever: where it pivots at rest, and a point of the star it
first bears on.
-}
type alias Click =
    { pivot : Point, tip : Point, star : Point, level : Int }


click : Click -> Solid
click c =
    Plan.bar (Plan.level c.level)
        { path = [ ( c.pivot, 0.14 ), ( c.tip, 0.05 ) ]
        , bosses = [ ( c.pivot, 0.26 ), ( c.tip, 0.11 ) ]
        , holes = [ ( c.pivot, 0.12 ) ]
        }


{-| The pawl with its pivot carried to `to` and sprung onto the outline.
-}
clickPose : Click -> Point -> List Point -> Pose
clickPose c to outline =
    let
        rest =
            dir c.pivot c.tip

        length =
            near c.pivot c.tip

        sense =
            if near (polar c.pivot length (rest + 0.01)) c.star < near c.tip c.star then
                1

            else
                -1

        heading =
            Motion.pawl { pivot = to, length = length, nose = 0.11, from = rest - sense * 0.5, sense = sense } outline
    in
    Plan.pose { from = c.pivot, to = to, angle = heading - rest }
