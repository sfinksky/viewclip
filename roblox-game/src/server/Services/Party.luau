--!nonstrict
-- Groups of up to three players at a portal: create, join, ready, start. Nothing is invited
-- or started without the player's own click, and leaving is always possible.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Text = require(Shared.Config.Text)
local Dungeon = require(script.Parent.Dungeon)
local E = Text.Error

local Party = {}
Party.Of = {} :: { [any]: any } -- session -> party
Party.Changed = function() end -- set by Bootstrap: every player sees the open parties

local function indexOf(party, session)
	for i, member in party.Members do
		if member.Session == session then
			return i
		end
	end
	return nil
end

function Party.Leave(session): (boolean, string?)
	local party = Party.Of[session]
	if not party then
		return false, E.PartyGone
	end
	Party.Of[session] = nil
	table.remove(party.Members, indexOf(party, session) :: number)
	Party.Changed()
	return true, nil
end
function Party.Create(session, rank, hard): (boolean, string?)
	hard = hard == true
	local ok, message = Dungeon.Check(session, rank, hard)
	if not ok then
		return false, message
	end
	if Party.Of[session] then
		Party.Leave(session)
	end
	Party.Of[session] = { Rank = rank, Hard = hard, Members = { { Session = session, Ready = true } } }
	Party.Changed()
	return true, nil
end
-- leaderId: UserId of any member of the party
function Party.Join(session, leaderId): (boolean, string?)
	local party = nil
	for other, each in Party.Of do
		if other.Player.UserId == leaderId then
			party = each
		end
	end
	if not party or Party.Of[session] == party then
		return false, E.PartyGone
	elseif #party.Members >= Balance.MaxParty then
		return false, E.PartyFull
	end
	local ok, message = Dungeon.Check(session, party.Rank, party.Hard)
	if not ok then
		return false, message
	end
	if Party.Of[session] then
		Party.Leave(session)
	end
	table.insert(party.Members, { Session = session, Ready = false })
	Party.Of[session] = party
	Party.Changed()
	return true, nil
end
function Party.Ready(session, ready): (boolean, string?)
	local party = Party.Of[session]
	if not party then
		return false, E.PartyGone
	end
	party.Members[indexOf(party, session) :: number].Ready = ready == true
	Party.Changed()
	return true, nil
end
function Party.Start(session): (boolean, string?)
	local party = Party.Of[session]
	if not party then
		return false, E.PartyGone
	elseif party.Members[1].Session ~= session then
		return false, E.PartyLeader
	end
	local sessions = {}
	for _, member in party.Members do
		if not member.Ready then
			return false, E.PartyReady
		end
		table.insert(sessions, member.Session)
	end
	local ok, message = Dungeon.Enter(sessions, party.Rank, party.Hard)
	if ok then
		for _, each in sessions do
			Party.Of[each] = nil
		end
		Party.Changed()
	end
	return ok, message
end

local function view(party)
	local members = {}
	for _, member in party.Members do
		table.insert(members, { Name = member.Session.Player.DisplayName, UserId = member.Session.Player.UserId, Ready = member.Ready })
	end
	return { Rank = party.Rank, Hard = party.Hard, Members = members }
end
function Party.View(session)
	return if Party.Of[session] then view(Party.Of[session]) else nil
end
function Party.List()
	local list, seen = {}, {}
	for _, party in Party.Of do
		if not seen[party] then
			seen[party] = true
			table.insert(list, view(party))
		end
	end
	return list
end
return Party
