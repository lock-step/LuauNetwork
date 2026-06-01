--//Network Module
--//Use at your own peril

--!strict

export type PortName = string
export type DisconnectResult = "Not Found" | "Successful"
export type Disconnect = () -> (DisconnectResult)
export type Connection = (...any) -> ()
export type Invoke = ((...any) -> any)

export type Port = {
	Name: PortName;
	Connect: (Connection) -> Disconnect?;
	Send: (...any) -> ();
	Get: (...any) -> any;
	
	SendAll: (...any) -> ();
	OnServerInvoke: Invoke?;
}

local Ports: {
	[PortName]: Port
} = {}

local Connections: {
	[PortName]: {Connection}
} = {}

local PLRS = game:GetService("Players")
local RNS = game:GetService("RunService")
	local IsServer = RNS:IsServer()
	local IsClient = RNS:IsClient()

if (IsServer) then
	Instance.new("RemoteEvent", script).Name = "Send"
	Instance.new("RemoteFunction", script).Name = "Get"
end

local Get: RemoteFunction = script:WaitForChild("Get") :: RemoteFunction
local Send: RemoteEvent = script:WaitForChild("Send") :: RemoteEvent
	local GenericEvent: RBXScriptSignal = if (IsServer) then Send.OnServerEvent else Send.OnClientEvent


local function TriggerPortConnections(PortName: PortName, ...)
	assert(Ports[PortName], `Port Name {PortName} doesn't exist.`)
	assert(Connections[PortName], `Something went wrong, there's no Connections table for {PortName}.`)
	
	local Conns: {Connection} = Connections[PortName]
	
	for _, Conn: Connection in ipairs(Conns) do
		task.spawn(Conn, ...)
	end
end

GenericEvent:Connect(function(...)
	local PortName: PortName = if (IsServer) then (select(2, ...)) else (select(1, ...))
	local Args: {any} = if (IsServer) then {(select(1, ...)), select(3, ...)} else {select(2, ...)}
	
	assert(PortName ~= nil, `Name Doesn't Exist`)
	assert(typeof(PortName) == "string", `Expected string, got {typeof(PortName)}.`)
	
	TriggerPortConnections(PortName, unpack(Args))
end)

if (IsServer) then
	function Get.OnServerInvoke(Player: Player, PortName: PortName, ...): any?
		local Port = Ports[PortName]
		
		if (Port) then
			local Invoke: Invoke? = Port.OnServerInvoke
			
			if (Invoke) then
				assert(typeof(Invoke) == "function", `OnServerInvoke for port {PortName} is something other than a callback function, what are you thinking?`)
				return Invoke(Player, ...)
			end
		end
		
		return nil
	end
end

return function(PortName: PortName): Port
	if (Ports[PortName]) then
		return Ports[PortName]
	end
	
	local Port = {
		Name = PortName;
	}
	
	Port.Connect = function(Callback: Connection): Disconnect?
		if (table.find(Connections[PortName], Callback) ~= nil) then
			return nil
		end
		
		table.insert(Connections[PortName], Callback)
		
		return function(): DisconnectResult
			local Index: number? = table.find(Connections[PortName], Callback)
			
			if (Index ~= nil) then
				local Target: Connection? = Connections[PortName][Index]
				
				if (Target ~= nil and Target == Callback) then
					table.remove(Connections[PortName], Index)
					return "Successful"
				end
			end
			
			return "Not Found"
		end
	end
	
	Port.Send = function(...)
		if (IsServer) then
			local Player: Player = (select(1, ...))
			assert(typeof(Player) == "Instance", `Player Parameter replaced with {typeof(Player)}`)

			if (Player.Parent == nil) then
				return
			end

			Send:FireClient(Player, PortName, select(2, ...))
		else
			Send:FireServer(PortName, ...)
		end
	end
	
	Port.Get = function(...)
		assert(IsClient, `Never use RemoteFunction to get Data from the Client.`)
		return Get:InvokeServer(PortName, ...)
	end
	
	Port.SendAll = function(...)
		assert(IsServer, `Client Cannot Send All`)
		Send:FireAllClients(PortName, ...)
	end
	
	Port = Port :: Port
	
	Ports[PortName] = Port
	Connections[PortName] = {}
	
	return Port
end
