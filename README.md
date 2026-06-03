# Network Module For Roblox Development
(Unrelated to built-in Network Objects)

I wanted to make a Network Module, which will serve peoples needs in regard to Client/Server communication.
It won't clutter your enviornment with a bunch of <b>RemoteEvents</b> and <b>RemoteFunctions</b> inside of folders upon folders of depth like how many people structure their projects.

Like the header says it is for <b>Roblox</b>, I don't even know where else Luau runs to be honest.
A typical place to put this Module would be in <b>ReplicatedStorage</b> because it is replicated to both the client and server, and is convenient to get to from either.

## Typical Usage with <b>Ping</b> Example:

This simple Ping tracker will send an event to the client every second and how fast the client responds will be recorded as the player's Ping.
If a player's Ping exceeds 15 seconds, it will automatically kick the player.

<b>Server Script in <i>ServerScriptService</i>:</b>
```luau
--!strict

local PLRS = game:GetService("Players")
local HTTPS = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
	local Network = require(RS.Network)
		local PING: Network.Port = Network("Ping")

local GetPing: BindableFunction = script.GetPing
local GetRelativePing: BindableFunction = script.GetRelativePing

local Debug: boolean = true --Change variable to true if you want printing

type RequestData = {Sent: number, Verify: string, Delay: thread}

local Requests: {
	[Player]: RequestData
} = {}

local Ping: {
	[Player]: number
} = {}

local PingDebouceTimer: number = 1
local PingKickout: number = 15

local function DelayKickout(Player: Player)
	Player:Kick("Ping Timeout")
end

local function SendRequest(Player: Player)
	if (not Player or not Player.Parent) then
		return
	end
	
	Requests[Player] = {Sent = os.clock(), Verify = HTTPS:GenerateGUID(false), Delay = task.delay(PingKickout, DelayKickout, Player)}
	PING.Send(Player, Requests[Player].Verify)
end

GetPing.OnInvoke = function(Player: Player): number
	return Ping[Player]
end

GetRelativePing.OnInvoke = function(Player: Player): number? --might rename, gets total delay based on ping and last request
	if (Ping[Player]) then
		return Ping[Player] + (os.time() - Requests[Player].Sent)
	end
	
	return nil
end

PING.OnServerInvoke = function(Player: Player): number
	return Ping[Player]
end

PING.Connect(function(Player: Player, GUID: string?)
	if (Player.Parent == nil) then return end
	
	if (not Requests[Player]) then
		SendRequest(Player)
		return
	end
	
	local RequestData: RequestData = Requests[Player]
	
	
	if (RequestData.Verify == GUID) then
		Requests[Player].Verify = HTTPS:GenerateGUID(false)
		coroutine.close(Requests[Player].Delay)
		
		local NewPing: number = (os.clock() - RequestData.Sent)
		Ping[Player] = NewPing
		
		if (Debug) then
			print(`Ping: {NewPing * 1000}`)
		end
		
		task.wait(PingDebouceTimer)
		
		SendRequest(Player)
	else
		Player:Kick("Ping Invalid")
	end
end)

PLRS.PlayerRemoving:Connect(function(Player: Player)
	Requests[Player] = nil
	Ping[Player] = nil
end)
```

<b>Client Script in <i>StarterPlayerScripts</i>:</b>
```luau
--!strict

local RS = game:GetService("ReplicatedStorage")
	local Network = require(RS:WaitForChild("Network"))
		local PING: Network.Port = Network("Ping")

PING.Connect(function(GUID: string)
	PING.Send(GUID)
end)

PING.Send()
```
