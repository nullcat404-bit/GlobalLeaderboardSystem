--!strict
-- // Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)

-- // Shared Config
local PlayerDataTemplate = require(ReplicatedStorage.Config.Data.PlayerDataTemplate)

-- // Store Initialization
local GameProfileStore = ProfileStore.New("PlayerData_V2", PlayerDataTemplate)
type PlayerProfile = typeof(assert(GameProfileStore:StartSessionAsync("", {})))

-- // Service Definition
local DataService = Knit.CreateService({
    Name = "DataService",
    Client = {},
    Profiles = {} :: { [Player]: PlayerProfile },
})

export type DataService = typeof(DataService)

-- // Methods
function DataService.GetProfile(self: DataService, player: Player)
    return self.Profiles[player]
end

function DataService.AddCoins(self: DataService, player: Player, amount: number)
    local profile = self.Profiles[player]
    if not profile then return end

    profile.Data.coins = (profile.Data.coins or 0) + amount

    local leaderstats = player:FindFirstChild("leaderstats")
    local coinsVal = leaderstats and leaderstats:FindFirstChild("Coins") :: IntValue?
    if coinsVal then
        coinsVal.Value = profile.Data.coins
    end

    local LeaderboardService = Knit.GetService("LeaderboardService")
    LeaderboardService:UpdateLocalMemoryScore(player, profile.Data.coins)
end

function DataService.PlayerAdded(self: DataService, player: Player)
    local profile = GameProfileStore:StartSessionAsync("Player_" .. player.UserId)

    if profile ~= nil then
        profile:AddUserId(player.UserId)

        -- // Reset coins to 0 on every Play session for testing clean incremental progress
        profile.Data.coins = 0

        local leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player

        local coinsValue = Instance.new("IntValue")
        coinsValue.Name = "Coins"
        coinsValue.Value = profile.Data.coins
        coinsValue.Parent = leaderstats

        profile.OnSessionEnd:Connect(function()
            self.Profiles[player] = nil
            player:Kick("Session safely terminated. Profile released.")
        end)

        if player:IsDescendantOf(Players) then
            self.Profiles[player] = profile
        else
            profile:EndSession()
        end
    else
        player:Kick("Failed to contact DataStoreService. Please rejoin.")
    end
end

-- // Knit Lifecycle
function DataService.KnitStart(self: DataService)
    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(function()
            self:PlayerAdded(player)
        end)
    end

    Players.PlayerAdded:Connect(function(player)
        self:PlayerAdded(player)
    end)

    Players.PlayerRemoving:Connect(function(player)
        local profile = self.Profiles[player]
        if profile then
            profile:EndSession()
        end
    end)

    -- // Balanced passive session economy loop (+2 coins every 5 seconds)
    task.spawn(function()
        while true do
            task.wait(5)
            for _, player in ipairs(Players:GetPlayers()) do
                self:AddCoins(player, 2)
            end
        end
    end)
end

return DataService