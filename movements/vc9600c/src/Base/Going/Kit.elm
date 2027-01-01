module Base.Going.Kit exposing (alongX, between, disc, part, photo, polar, ratchetModule, spoked, stud, tau)

import Cad.Solid exposing (Solid(..))
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), Part)


tau : Float
tau =
    2 * pi


{-| Chosen so that the photographed 22-tooth pinion at (7.1, -0.8) meshes with the 84 on the barrel arbor.
-}
ratchetModule : Float
ratchetModule =
    2 * sqrt (4.2 ^ 2 + 0.8 ^ 2) / (84 + 22)


polar : Point -> Float -> Float -> Point
polar =
    Gear.pointAt


{-| The point at `da` from `a` and `db` from `b`; `side` 1 is left of a -> b.
-}
between : Point -> Float -> Point -> Float -> Float -> Point
between ( ax, ay ) da ( bx, by ) db side =
    let
        d =
            sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2)

        along =
            (da * da - db * db + d * d) / (2 * d)

        across =
            side * sqrt (da * da - along * along)
    in
    ( ax + (along * (bx - ax) - across * (by - ay)) / d, ay + (along * (by - ay) + across * (bx - ax)) / d )


part : String -> String -> Int -> Int -> Solid -> Part
part id name level color solid =
    { id = id, name = name, group = "Base.Going", solid = solid, color = color, level = level, evidence = Inferred, source = "proposed train and keyless work" }


photo : Part -> Part
photo p =
    { p | evidence = Photo, source = "press pictures, MOVEMENT.md" }


disc : Point -> Float -> Float -> Float -> Solid
disc at from to radius =
    Gear.disc { at = at, z = from, height = to - from, radius = radius, bore = 0 }


stud : Point -> Float -> Float -> Float -> Solid
stud =
    disc


spoked : Point -> Float -> Float -> Int -> Float -> Float -> Float -> Solid
spoked at from to teeth module_ phase bore =
    Gear.wheel { at = at, z = from, height = to - from, teeth = teeth, module_ = module_, phase = phase, bore = bore, arms = 5 }


{-| A solid drawn about +z, laid along the stem: its height becomes x, and its x axis points down (-z).
-}
alongX : Solid -> Solid
alongX =
    AlongX Layout.stemZ
