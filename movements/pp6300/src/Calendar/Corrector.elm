module Calendar.Corrector exposing (Corrector, parts, poses, springOf, studs)

{-| A corrector: a lever from the flank of the case, sprung back, whose pawl
steps a star by one tooth when the stylus pushes the lever in.
-}

import Calendar.Parts as Parts
import Calendar.Plan as Plan exposing (Point, add, dir, near, polar)
import Kit
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State


type alias Corrector =
    { id : String
    , name : String
    , which : State.Corrector
    , nose : Point -- at the rim, facing the case's push piece
    , pivot : Point
    , bend : List Point -- of the input arm
    , end : Point -- where the pawl pivots
    , tip : Point
    , star : Point
    , level : Int
    , pawlLevel : Int
    , flank : Float -- the side of the input arm its spring lies on
    , post : Maybe Float -- a post in the main plate, from this height
    , sprung : Maybe Point -- the end of a tail for the spring, if it cannot lie on the input arm
    }


{-| How far the nose goes in.
-}
stroke : Float
stroke =
    0.5


swing : Corrector -> Float
swing c =
    let
        sense =
            if near (Plan.rotateAbout c.pivot 0.01 c.nose) ( 0, 0 ) < near c.nose ( 0, 0 ) then
                1

            else
                -1
    in
    sense * stroke / near c.pivot c.nose


clickOf : Corrector -> Parts.Click
clickOf c =
    { pivot = c.end, tip = c.tip, star = c.star, level = c.pawlLevel }


springPin : Corrector -> Point
springPin c =
    let
        first =
            case c.sprung of
                Just other ->
                    other

                Nothing ->
                    List.head c.bend |> Maybe.withDefault c.nose
    in
    polar c.pivot (0.6 * near c.pivot first) (dir c.pivot first)


springOf : Corrector -> Parts.Spring
springOf c =
    { pivot = c.pivot, pin = springPin c, pinRadius = 0.24, flank = c.flank, level = c.level }


post : Point -> Float -> Float -> Float -> Part.Finish -> String -> String -> Part.Evidence -> Part
post p radius from to finish id name evidence =
    Part.new { id = id, name = name, finish = finish, evidence = evidence }
        (Kit.revolve (Plan.at p)
            [ ( 0, from )
            , ( radius, from )
            , ( radius, to )
            , ( radius + 0.14, to )
            , ( radius + 0.14, to + 0.018 )
            , ( 0, to + 0.018 )
            ]
        )


{-| The studs it needs in the module's plate.
-}
studs : Corrector -> List ( Point, Float )
studs c =
    case c.post of
        Nothing ->
            [ ( c.pivot, 0.2 ), ( Parts.springAt (springOf c), 0.18 ) ]

        Just _ ->
            []


parts : Part.Evidence -> Corrector -> List Part
parts evidence c =
    let
        z =
            Plan.level c.level

        s =
            springOf c

        pawlZ =
            Plan.level c.pawlLevel

        -- the pin the pawl turns on, up or down to its level
        riser =
            if c.pawlLevel == c.level then
                []

            else
                [ Plan.disc c.end (Kit.span (min z.low pawlZ.low) (max z.high pawlZ.high)) 0.12 ]

        lever =
            Plan.bar z
                { path = List.map (\p -> ( p, 0.2 )) (c.nose :: c.bend ++ [ c.pivot, c.end ])
                , bosses = [ ( c.nose, 0.4 ), ( c.pivot, 0.42 ), ( c.end, 0.25 ), ( s.pin, s.pinRadius ) ]
                , holes = [ ( c.pivot, 0.2 ) ]
                }

        tail =
            case c.sprung of
                Just to ->
                    [ Plan.bar z
                        { path = [ ( c.pivot, 0.2 ), ( to, 0.18 ) ]
                        , bosses = [ ( c.pivot, 0.42 ), ( s.pin, s.pinRadius ) ]
                        , holes = [ ( c.pivot, 0.2 ) ]
                        }
                    ]

                Nothing ->
                    []

        new id name finish solid =
            Part.new { id = c.id ++ id, name = c.name ++ name, finish = finish, evidence = evidence } solid

        held =
            case c.post of
                Nothing ->
                    [ new "-stud" " screw" Steel (Parts.stud c.pivot { radius = 0.2, head = 0.36, from = z.low })
                    , new "-spring-stud" " spring stud" Steel (Parts.springStud s)
                    ]

                Just from ->
                    [ post c.pivot 0.2 from z.high Steel (c.id ++ "-stud") (c.name ++ " post") evidence
                    , post (Parts.springAt s) 0.198 from z.high Steel (c.id ++ "-spring-stud") (c.name ++ " spring post") evidence
                    ]
    in
    [ new "" " lever" Steel (Kit.union (lever :: riser ++ tail))
    , new "-pawl" " pawl" Steel (Parts.click (clickOf c))
    , new "-spring"
        " spring"
        Steel
        (case c.post of
            Nothing ->
                Parts.spring s

            -- an eye round the post the wire springs from
            Just _ ->
                Kit.union [ Parts.spring s, Kit.tube (Plan.at (Parts.springAt s)) z 0.3 0.198 ]
        )
    ]
        ++ held


{-| `push` is 0 at rest and 1 with the stylus in; `outline` is the star's.
-}
poses : Corrector -> Float -> List Point -> List ( String, Pose )
poses c push outline =
    let
        angle =
            push * swing c

        turned =
            Plan.rotateAbout c.pivot angle

        s =
            springOf c
    in
    [ ( c.id, Plan.turn c.pivot angle )
    , ( c.id ++ "-pawl", Parts.clickPose (clickOf c) (turned c.end) outline )
    , ( c.id ++ "-spring", Parts.springPose s (turned s.pin) )
    ]
