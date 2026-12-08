--!strict
-- RagdollConfig (coder-systems): суставы R15 для рэгдолла (удар битой, поимка хранителем). Образец — Snowboard BoneConfig.
-- Kind: Ball (BallSocket: Cone — конус, Twist — скрутка) | Hinge (Lower/Upper, градусы). Friction — вязкость сустава.
export type Joint = { Kind: "Ball" | "Hinge", Axis: ("Up" | "Down")?, Cone: number?, Twist: number?, Lower: number?, Upper: number?, Friction: number }

local RagdollConfig = {}

RagdollConfig.Joints = {
	Neck = { Kind = "Ball", Axis = "Up", Cone = 35, Twist = 45, Friction = 2 },
	Waist = { Kind = "Ball", Axis = "Up", Cone = 30, Twist = 35, Friction = 3 },
	LeftShoulder = { Kind = "Ball", Axis = "Down", Cone = 100, Twist = 70, Friction = 1 },
	RightShoulder = { Kind = "Ball", Axis = "Down", Cone = 100, Twist = 70, Friction = 1 },
	LeftElbow = { Kind = "Hinge", Lower = 0, Upper = 140, Friction = 0.6 },
	RightElbow = { Kind = "Hinge", Lower = 0, Upper = 140, Friction = 0.6 },
	LeftWrist = { Kind = "Ball", Axis = "Down", Cone = 55, Twist = 25, Friction = 0.3 },
	RightWrist = { Kind = "Ball", Axis = "Down", Cone = 55, Twist = 25, Friction = 0.3 },
	LeftHip = { Kind = "Ball", Axis = "Down", Cone = 75, Twist = 30, Friction = 2 },
	RightHip = { Kind = "Ball", Axis = "Down", Cone = 75, Twist = 30, Friction = 2 },
	LeftKnee = { Kind = "Hinge", Lower = -140, Upper = 0, Friction = 1 },
	RightKnee = { Kind = "Hinge", Lower = -140, Upper = 0, Friction = 1 },
	LeftAnkle = { Kind = "Ball", Axis = "Down", Cone = 35, Twist = 12, Friction = 0.5 },
	RightAnkle = { Kind = "Ball", Axis = "Down", Cone = 35, Twist = 12, Friction = 0.5 },
} :: { [string]: Joint }

RagdollConfig.FrictionScale = 16
RagdollConfig.CollisionGroup = "Ragdoll" -- части тела в рэгдолле не толкают друг друга

return RagdollConfig
