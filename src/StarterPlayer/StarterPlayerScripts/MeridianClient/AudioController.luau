local SoundService=game:GetService("SoundService")
local Audio={}
function Audio.new(parent)
	local folder=Instance.new("Folder") folder.Name="MeridianAudio" folder.Parent=parent
	local output=Instance.new("AudioDeviceOutput") output.Parent=folder
	local function source(name,asset,volume,rate,loop)
		local audio=Instance.new("AudioPlayer")
		audio.Name=name audio.Asset="rbxasset://sounds/"..asset
		audio.PlaybackSpeed=rate audio.Volume=volume audio.Looping=loop==true audio.Parent=folder
		local wire=Instance.new("Wire") wire.SourceInstance=audio wire.TargetInstance=output wire.Parent=audio
		return audio
	end
	local cue=source("Relay","switch.wav",.13,1,false)
	local beat=source("Pulse","collide.wav",.1,1,false)
	beat.Asset="rbxassetid://114700932959965"
	local step=source("Step","action_footsteps_plastic.mp3",.11,1,false)
	local chase=source("Pursuit","action_footsteps_plastic.mp3",.05,.48,true)
	local notes={Listener=.66,Reflection=1.48,Watcher=.72,Shadow=.49,Mimic=1.03,["Shy One"]=1.35,Crawler=.82,Spider=1.83,Janitor=.58,Collector=.44}
	local lastBeat,lastStep=0,0
	local function hit(sound,vol,rate)
		sound.Volume=vol sound.PlaybackSpeed=rate
		sound:Stop() sound.TimePosition=0 sound:Play()
	end
	local bed=Instance.new("AudioPlayer")
	bed.Name="Night broadcast" bed.Asset="rbxassetid://1837115475" bed.Looping=true bed.Volume=0 bed.Parent=folder
	local wet=Instance.new("AudioReverb") wet.DecayTime=1.65 wet.WetLevel=-18 wet.DryLevel=0 wet.Parent=folder
	local function connect(from,to)
		local w=Instance.new("Wire") w.SourceInstance=from w.TargetInstance=to w.Parent=folder
		return w
	end
	connect(bed,wet)
	local sourceNode=Instance.new("Attachment")
	sourceNode.Name="Lounge speaker"
	sourceNode.Parent=workspace.Terrain
	local speaker=Instance.new("AudioEmitter")
	speaker:SetDistanceAttenuation({[0]=1,[12]=.95,[45]=.69,[68]=.41,[84]=0})
	speaker.Parent=sourceNode
	connect(wet,speaker)
	local hotel=workspace.Meridian:WaitForChild("Meridian Hotel")
	local fade=0
	local function score(state,root,volume,music,dt)
		local base=hotel:FindFirstChild("Foundation")
		local inside=false
		if base and root and (state.view=="lobby" or state.view=="waiting") then
			local offset=base.CFrame:PointToObjectSpace(root.Position)
			inside=math.abs(offset.X)<46 and math.abs(offset.Z)<41 and offset.Y>0 and offset.Y<18
			if inside then sourceNode.WorldPosition=base.CFrame:PointToWorldSpace(Vector3.new(-15,10,5)) end
		end
		fade=math.clamp(fade+dt*(inside and .36 or -.65),0,1)
		bed.Volume=.18*volume*music*fade*fade*(3-2*fade)
		if inside and not bed.IsPlaying and bed.IsReady then bed:Play()
		elseif fade==0 and bed.IsPlaying then bed:Stop() end
	end
	local self={}
	function self.signal(kind,msg,vol,scare)
		local rate=notes[msg] or ({door=.69,buy=1.2,success=1.43,shock=.51,voice=.57,hurt=.71})[kind]
		if rate then hit(cue,vol*(kind=="shock" and (.10+.19*scare) or .17),rate) end
	end
	function self.step(state,vol,hum,root,fear,music,dt)
		score(state,root,vol,music,dt)
		local now=os.clock()
		if fear>.03 and now-lastBeat>1.13-fear*.65 then
			lastBeat=now hit(beat,vol*fear*.23,.84+fear*.25)
		end
		vol*=1-.43*fear
		if fear>.62 then
			chase.Volume=vol*(fear-.58)*.28
			if not chase.IsPlaying then chase:Play() end
		elseif chase.IsPlaying then chase:Stop() end
		if hum and root and state.view=="floor" and hum.MoveDirection.Magnitude>.15 and not state.hidden then
			local sprint=root.AssemblyLinearVelocity.Magnitude>15
			if now-lastStep>(sprint and .29 or .45) then
				lastStep=now
				local material=hum.FloorMaterial
				local rate=material==Enum.Material.DiamondPlate and 1.25 or material==Enum.Material.WoodPlanks and .81 or 1
				hit(step,vol*.11,rate)
			end
		end
	end
	return self
end
return Audio