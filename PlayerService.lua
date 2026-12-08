-- ServerScriptService/Services/PlayerService (ModuleScript)
local Players = game:GetService('Players')
local RS = game:GetService('ReplicatedStorage')
local Shared = RS:WaitForChild('Shared')
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local Signal = require(Shared.Signal)
local Util = require(Shared.Util)

local Attr, Role, State = Types.Attr, Types.Role, Types.PlayerState

local PlayerService = {}
PlayerService.PlayerJoined = Signal.new()   -- (player)
PlayerService.PlayerLeft = Signal.new()     -- (player, wasParticipant)

local present = {}        -- [Player] = true  (서버에 있는 전원)
local participants = {}   -- [UserId] = true  (이번 라운드 참가자)

local function resetPlayer(player)
    player:SetAttribute(Attr.Role, Role.Lobby)
    player:SetAttribute(Attr.State, State.Normal)
    player:SetAttribute(Attr.Hits, 0)
    player:SetAttribute(Attr.HeldItem, '')
    player:SetAttribute(Attr.RoundPoints, 0)
    player:SetAttribute(Attr.Stamina, Config.SPRINT.MAX_STAMINA)
    player:SetAttribute(Attr.Carrying, '')
    player:SetAttribute(Attr.AttackReadyAt, 0)
    player:SetAttribute(Attr.CarryEndsAt, 0)
    player:SetAttribute(Attr.StunEndsAt, 0)
    player:SetAttribute(Attr.InvulnerableUntil, 0)
    player:SetAttribute(Attr.CookStage, '')
    player:SetAttribute(Attr.CookProgress, 0)
    player:SetAttribute(Attr.CookEndsAt, 0)
    player:SetAttribute(Attr.Spectating, false)
end

local function onAdded(player)
    present[player] = true
    resetPlayer(player)
    player:SetAttribute(Attr.KungyaClass, Config.DEFAULT_CLASS)
    PlayerService.PlayerJoined:Fire(player)
end

local function onRemoving(player)
    local wasParticipant = participants[player.UserId] == true
    present[player] = nil
    participants[player.UserId] = nil
    PlayerService.PlayerLeft:Fire(player, wasParticipant)
end

-- 서버에 있는 전체 인원 수
function PlayerService.GetPlayerCount()
    return Util.Count(present)
end

function PlayerService.IsParticipant(player)
    return participants[player.UserId] == true
end

-- 참가자 중 아직 서버에 남아 있는 사람
function PlayerService.GetParticipants()
    local list = {}
    for player in pairs(present) do
        if participants[player.UserId] then
            table.insert(list, player)
        end
    end
    return list
end

-- 대기 중인 사람 (참가자가 아닌 접속자)
function PlayerService.GetWaiters()
    local list = {}
    for player in pairs(present) do
        if not participants[player.UserId] then
            table.insert(list, player)
        end
    end
    return list
end

-- 라운드 시작 시점에 호출: 현재 접속자 전원을 참가자로 확정한다
function PlayerService.SnapshotParticipants()
    participants = {}
    local list = {}
    for player in pairs(present) do
        participants[player.UserId] = true
        table.insert(list, player)
    end
    return list
end

-- 라운드 종료 후 호출: 참가자 목록을 비우고 전원을 로비 상태로 되돌린다
function PlayerService.ClearParticipants()
    participants = {}
    for player in pairs(present) do
        resetPlayer(player)
    end
end

function PlayerService.Init(services)
end

function PlayerService.Start()
    Players.PlayerAdded:Connect(onAdded)
    Players.PlayerRemoving:Connect(onRemoving)
    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(onAdded, player)   — Start 전에 이미 들어온 플레이어
    end
end

return PlayerService
