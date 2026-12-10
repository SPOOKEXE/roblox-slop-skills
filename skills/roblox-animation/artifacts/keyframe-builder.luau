--!strict
-- KeyframeBuilder (ModuleScript for edit mode: the command bar, a plugin, or studio mcp execute_luau with
-- datamodel_type Edit). builds a KeyframeSequence for a rig from a table of key poses, then holds the rig at
-- any time of the clip so each key pose and in-between can be screenshotted without a playtest.
--
-- a pose is a joint offset from the rest pose (the CFrame the engine writes to the joint's Transform), keyed by
-- the name of the part that joint moves. joints are Motor6Ds, or AnimationConstraints on avatar rigs. every key lists every part the clip animates. joints the clip never
-- names get weight-0 placeholder poses, so they stay free for other tracks (legs-only run, arms-only aim).
--
-- usage:
--   local K = require(path.to.KeyframeBuilder)
--   local swing = K.Build(rig, {
--       Name = "LightSwing",
--       Priority = Enum.AnimationPriority.Action,
--       Keys = {
--           { Time = 0.00, Poses = { UpperTorso = CFrame.identity, RightUpperArm = CFrame.identity } },
--           { Time = 0.10, Marker = "Windup",
--             Poses = { UpperTorso = CFrame.Angles(0, math.rad(-25), 0), RightUpperArm = CFrame.Angles(math.rad(-120), 0, 0) } },
--           { Time = 0.16, Marker = "Hit", Easing = Enum.PoseEasingStyle.CubicV2,
--             Poses = { UpperTorso = CFrame.Angles(0, math.rad(30), 0), RightUpperArm = CFrame.Angles(math.rad(60), 0, 0) } },
--           { Time = 0.45, Marker = "End", Poses = { UpperTorso = CFrame.identity, RightUpperArm = CFrame.identity } },
--       },
--   })
--   swing.Parent = game:GetService("ServerStorage") -- the source the user publishes from
--   K.Hold(rig, swing, 0.16)                         -- then screen_capture from the shot list camera
--   K.Reset(rig)
--
-- the id Hold registers is temporary and works only inside studio. a live game plays the clip only after
-- it is published under the experience owner and its asset id is used instead.
-- run Hold once on a known pose and compare the shot to what was keyed before trusting a whole strip.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")

export type Key = {
	Time: number, -- seconds from the start. the first key is at 0
	Poses: { [string]: CFrame }, -- part name -> joint offset from the rest pose
	Marker: string?, -- fires AnimationTrack:GetMarkerReachedSignal(Marker) when this key is reached
	Easing: Enum.PoseEasingStyle?, -- shapes the move from this key to the next. default Linear
	Direction: Enum.PoseEasingDirection?, -- named backwards from TweenService, so check it in a held frame
}

export type Spec = {
	Keys: { Key },
	Name: string?,
	Loop: boolean?, -- a looping clip ends on the same pose it starts on
	Priority: Enum.AnimationPriority?,
}

type Children = { [BasePart]: { BasePart } }

local KeyframeBuilder = {}

local function getRoot(rig: Model): BasePart
	local root = rig.PrimaryPart or rig:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		error("[KeyframeBuilder] rig needs a PrimaryPart or a HumanoidRootPart")
	end
	return root
end

-- the two parts a joint connects, parent side first. nil for anything that is not a rig joint
local function jointParts(instance: Instance): (BasePart?, BasePart?)
	if instance:IsA("Motor6D") then
		return instance.Part0, instance.Part1
	elseif instance:IsA("AnimationConstraint") then
		local attachment0, attachment1 = instance.Attachment0, instance.Attachment1
		local parent = attachment0 and attachment0.Parent
		local child = attachment1 and attachment1.Parent
		if parent and child and parent:IsA("BasePart") and child:IsA("BasePart") then
			return parent, child
		end
	end
	return nil, nil
end

-- the parts each part carries, read from the rig's joints
local function getChildren(rig: Model): Children
	local children: Children = {}
	for _, descendant in rig:GetDescendants() do
		local parent, child = jointParts(descendant)
		if parent and child then
			local list = children[parent]
			if not list then
				list = {}
				children[parent] = list
			end
			table.insert(list, child)
		end
	end
	return children
end

local function getAnimator(rig: Model): Animator
	local controller: Instance? = rig:FindFirstChildOfClass("Humanoid")
		or rig:FindFirstChildOfClass("AnimationController")
	if not controller then
		error("[KeyframeBuilder] rig needs a Humanoid or an AnimationController")
	end
	local existing = controller:FindFirstChildOfClass("Animator")
	if existing then
		return existing
	end
	local animator = Instance.new("Animator")
	animator.Parent = controller
	return animator
end

-- errors on anything that would build a clip that plays wrong without saying so
local function validate(rig: Model, root: BasePart, spec: Spec)
	local keys = spec.Keys
	if #keys < 2 then
		error("[KeyframeBuilder] a clip needs at least two keys")
	end
	if keys[1].Time ~= 0 then
		error("[KeyframeBuilder] the first key must be at Time 0")
	end
	for index, key in keys do
		if index > 1 and key.Time <= keys[index - 1].Time then
			error(`[KeyframeBuilder] key {index} is not later than key {index - 1}`)
		end
		for partName in key.Poses do
			local part = rig:FindFirstChild(partName, true)
			if not part or not part:IsA("BasePart") then
				error(`[KeyframeBuilder] key {index} names "{partName}", which is not a part of the rig`)
			end
			if part == root then
				error(`[KeyframeBuilder] "{partName}" is the root part. it has no joint to pose`)
			end
		end
		for partName in keys[1].Poses do
			if not key.Poses[partName] then
				error(`[KeyframeBuilder] key {index} is missing "{partName}". every key lists every animated part`)
			end
		end
		for partName in key.Poses do
			if not keys[1].Poses[partName] then
				error(`[KeyframeBuilder] key {index} adds "{partName}", which key 1 does not list`)
			end
		end
	end
end

-- the pose for one part and everything it carries. nil when neither it nor anything below it is animated
local function buildPose(part: BasePart, key: Key, children: Children): Pose?
	local subPoses: { Pose } = {}
	local carried = children[part]
	if carried then
		for _, child in carried do
			local sub = buildPose(child, key, children)
			if sub then
				table.insert(subPoses, sub)
			end
		end
	end

	local offset = key.Poses[part.Name]
	if not offset and #subPoses == 0 then
		return nil
	end

	local pose = Instance.new("Pose")
	pose.Name = part.Name
	pose.Weight = if offset then 1 else 0
	pose.CFrame = offset or CFrame.identity
	pose.EasingStyle = key.Easing or Enum.PoseEasingStyle.Linear
	pose.EasingDirection = key.Direction or Enum.PoseEasingDirection.Out
	for _, sub in subPoses do
		pose:AddSubPose(sub)
	end
	return pose
end

-- returns an unparented KeyframeSequence. parent it somewhere saved (ServerStorage) to keep the source
function KeyframeBuilder.Build(rig: Model, spec: Spec): KeyframeSequence
	local root = getRoot(rig)
	validate(rig, root, spec)
	local children = getChildren(rig)
	if not children[root] then
		error("[KeyframeBuilder] no joints lead out of the root part. is the rig built and unbroken?")
	end

	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = spec.Name or "Clip"
	sequence.Loop = spec.Loop == true
	sequence.Priority = spec.Priority or Enum.AnimationPriority.Action

	for _, key in spec.Keys do
		local keyframe = Instance.new("Keyframe")
		keyframe.Time = key.Time
		local rootPose = buildPose(root, key, children)
		if rootPose then
			keyframe:AddPose(rootPose)
		end
		if key.Marker then
			local marker = Instance.new("KeyframeMarker")
			marker.Name = key.Marker
			keyframe:AddMarker(marker)
		end
		sequence:AddKeyframe(keyframe)
	end
	return sequence
end

-- puts every joint back to its rest pose and stops preview tracks. call it when the shots are taken
function KeyframeBuilder.Reset(rig: Model)
	local animator = getAnimator(rig)
	for _, track in animator:GetPlayingAnimationTracks() do
		track:Stop(0)
	end
	animator:StepAnimations(0)
	for _, descendant in rig:GetDescendants() do
		if descendant:IsA("Motor6D") or descendant:IsA("AnimationConstraint") then
			-- both joint classes have Transform, and the checker cannot write through the union
			(descendant :: any).Transform = CFrame.identity
		end
	end
end

-- holds the rig at `time` seconds of the clip. the rig must be in Workspace. StepAnimations needs command bar
-- or plugin level: if it is refused, or the rig does not move, play the clip in a playtest and capture there
function KeyframeBuilder.Hold(rig: Model, sequence: KeyframeSequence, time: number): AnimationTrack
	KeyframeBuilder.Reset(rig)

	local lastTime = 0
	for _, keyframe in sequence:GetKeyframes() do
		if keyframe:IsA("Keyframe") then
			lastTime = math.max(lastTime, keyframe.Time)
		end
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)
	local track = getAnimator(rig):LoadAnimation(animation)
	track:Play(0, 1, 1)
	-- stop just short of the end, where a clip that does not loop would finish and drop its pose
	getAnimator(rig):StepAnimations(math.clamp(time, 0, math.max(lastTime - 1 / 240, 0)))
	return track
end

return KeyframeBuilder
