--!strict
-- // Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // Packages
local Trove = require(ReplicatedStorage.Packages.Trove)

-- // Shared Modules
local NumberUtils = require(ReplicatedStorage.Modules.Utils.NumberUtils)

-- // Class Definition
local LeaderboardRow = {}
LeaderboardRow.__index = LeaderboardRow

-- // Types
export type LeaderboardEntry = {
    userId: number,
    score: number,
    rank: number,
    mockName: string?
}

export type PlayerCacheEntry = {
    name: string,
    thumb: string
}

-- // Private Functions
local function applyStyling(instance: Frame, data: LeaderboardEntry, rankLbl: TextLabel)
    local isLocalPlayer = (data.userId == Players.LocalPlayer.UserId)
    
    instance.BackgroundColor3 = isLocalPlayer and Color3.fromRGB(45, 60, 80) or Color3.fromRGB(30, 35, 45)
    
    local highlight = instance:FindFirstChild("LocalHighlight") :: UIStroke?
    if isLocalPlayer and not highlight then
        local newHighlight = Instance.new("UIStroke")
        newHighlight.Name = "LocalHighlight"
        newHighlight.Color = Color3.fromRGB(0, 220, 255)
        newHighlight.Thickness = 2.0
        newHighlight.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        newHighlight.Parent = instance
        highlight = newHighlight
    end
    
    if highlight then
        highlight.Enabled = isLocalPlayer
    end

    if data.rank == 1 then
        rankLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
    elseif data.rank == 2 then
        rankLbl.TextColor3 = Color3.fromRGB(220, 225, 230)
    elseif data.rank == 3 then
        rankLbl.TextColor3 = Color3.fromRGB(210, 140, 70)
    else
        rankLbl.TextColor3 = Color3.fromRGB(180, 190, 200)
    end
end

local function loadPlayerIdentity(
    instance: Frame,
    data: LeaderboardEntry,
    index: number, 
    playerCache: {[number]: PlayerCacheEntry}, 
    nameLbl: TextLabel, 
    avatarImg: ImageLabel,
    inServerPlayer: Player?
)
    local cached = playerCache[data.userId]
    if cached then
        nameLbl.Text = cached.name
        avatarImg.Image = cached.thumb
        return
    end

    task.spawn(function()
        task.wait((index - 1) * 0.04)

        local username = inServerPlayer and inServerPlayer.Name or (data.mockName or ("Player_" .. tostring(data.userId)))
        if not (inServerPlayer or data.mockName) then
            local successName, resultName = pcall(function()
                return Players:GetNameFromUserIdAsync(data.userId)
            end)
            username = (successName and resultName) and resultName or username
        end

        local thumbUrl = "rbxasset://textures/ui/GuiImagePlaceholder.png"
        local successThumb, content, isReady = pcall(function()
            return Players:GetUserThumbnailAsync(
                data.userId,
                Enum.ThumbnailType.HeadShot,
                Enum.ThumbnailSize.Size150x150
            )
        end)
        
        thumbUrl = (successThumb and isReady and content) and content or thumbUrl

        playerCache[data.userId] = {
            name = username,
            thumb = thumbUrl
        }

        if instance and instance.Parent then
            nameLbl.Text = username
            avatarImg.Image = thumbUrl
        end
    end)
end

-- // Constructor
function LeaderboardRow.new(
    template: Frame, 
    data: LeaderboardEntry, 
    parent: ScrollingFrame, 
    index: number,
    playerCache: {[number]: PlayerCacheEntry}
)
    assert(typeof(template) == "Instance" and template:IsA("Frame"), "LeaderboardRow requires a valid Frame template")
    assert(typeof(data) == "table" and type(data.userId) == "number", "LeaderboardRow requires valid LeaderboardEntry data")
    assert(typeof(parent) == "Instance" and parent:IsA("ScrollingFrame"), "LeaderboardRow requires a ScrollingFrame parent")

    local self = setmetatable({
        Instance = template:Clone(),
        Data = data,
        _trove = Trove.new(),
    }, LeaderboardRow)

    self.Instance.Name = string.format("Rank_%04d", data.rank)
    self.Instance.LayoutOrder = data.rank
    self.Instance.Visible = true

    local rankLbl = (self.Instance:FindFirstChild("Rank") or Instance.new("TextLabel", self.Instance)) :: TextLabel
    local avatarImg = (self.Instance:FindFirstChild("Avatar") or Instance.new("ImageLabel", self.Instance)) :: ImageLabel
    local nameLbl = (self.Instance:FindFirstChild("Name") or Instance.new("TextLabel", self.Instance)) :: TextLabel
    local scoreLbl = (self.Instance:FindFirstChild("Score") or Instance.new("TextLabel", self.Instance)) :: TextLabel

    rankLbl.Text = "#" .. tostring(data.rank)
    scoreLbl.Text = NumberUtils.Abbreviate(data.score)

    local inServerPlayer = Players:GetPlayerByUserId(data.userId)
    local initialName = inServerPlayer and inServerPlayer.Name or (data.mockName or ("Player_" .. tostring(data.userId)))
    nameLbl.Text = initialName

    avatarImg.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"

    applyStyling(self.Instance, data, rankLbl)
    loadPlayerIdentity(self.Instance, data, index, playerCache, nameLbl, avatarImg, inServerPlayer)

    self.Instance.Parent = parent
    self._trove:Add(self.Instance)

    return self
end

export type LeaderboardRow = typeof(LeaderboardRow.new(
    Instance.new("Frame"),
    {} :: LeaderboardEntry,
    Instance.new("ScrollingFrame"),
    0,
    {}
))

-- // Methods
function LeaderboardRow.Destroy(self: LeaderboardRow)
    self._trove:Clean()
end

return LeaderboardRow