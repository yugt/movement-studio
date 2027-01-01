module Pose exposing (Pose, Vec3, andThen, apply, encode, move, still, turn, turnAbout)

{-| A rigid motion: a rotation (unit quaternion) followed by a translation.
Millimetres and radians, counter-clockwise seen from +z.
-}

import Json.Encode as E


type alias Vec3 =
    ( Float, Float, Float )


type alias Pose =
    { qx : Float, qy : Float, qz : Float, qw : Float, x : Float, y : Float, z : Float }


still : Pose
still =
    Pose 0 0 0 1 0 0 0


move : Float -> Float -> Float -> Pose
move =
    Pose 0 0 0 1


{-| Turn about the axis parallel to z through a point of the plane.
-}
turn : ( Float, Float ) -> Float -> Pose
turn ( cx, cy ) angle =
    turnAbout ( cx, cy, 0 ) ( 0, 0, 1 ) angle


{-| Turn about the axis through a point. The axis need not be a unit vector.
-}
turnAbout : Vec3 -> Vec3 -> Float -> Pose
turnAbout through ( ax, ay, az ) angle =
    let
        s =
            sin (angle / 2) / sqrt (ax * ax + ay * ay + az * az)

        spin =
            Pose (ax * s) (ay * s) (az * s) (cos (angle / 2)) 0 0 0

        ( px, py, pz ) =
            through

        ( rx, ry, rz ) =
            apply spin through
    in
    { spin | x = px - rx, y = py - ry, z = pz - rz }


{-| The image of a point.
-}
apply : Pose -> Vec3 -> Vec3
apply p ( vx, vy, vz ) =
    let
        tx =
            2 * (p.qy * vz - p.qz * vy)

        ty =
            2 * (p.qz * vx - p.qx * vz)

        tz =
            2 * (p.qx * vy - p.qy * vx)
    in
    ( vx + p.qw * tx + p.qy * tz - p.qz * ty + p.x
    , vy + p.qw * ty + p.qz * tx - p.qx * tz + p.y
    , vz + p.qw * tz + p.qx * ty - p.qy * tx + p.z
    )


{-| `first |> andThen next` moves by `first`, then by `next`.
-}
andThen : Pose -> Pose -> Pose
andThen next first =
    let
        ( x, y, z ) =
            apply next ( first.x, first.y, first.z )

        a =
            next

        b =
            first
    in
    { qx = a.qw * b.qx + a.qx * b.qw + a.qy * b.qz - a.qz * b.qy
    , qy = a.qw * b.qy - a.qx * b.qz + a.qy * b.qw + a.qz * b.qx
    , qz = a.qw * b.qz + a.qx * b.qy - a.qy * b.qx + a.qz * b.qw
    , qw = a.qw * b.qw - a.qx * b.qx - a.qy * b.qy - a.qz * b.qz
    , x = x
    , y = y
    , z = z
    }


{-| `[ qx, qy, qz, qw, x, y, z ]`, as the renderer and the checks read it.
-}
encode : Pose -> E.Value
encode p =
    E.list E.float [ p.qx, p.qy, p.qz, p.qw, p.x, p.y, p.z ]
