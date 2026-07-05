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

type self = {
    Instance: Frame,
    Data: LeaderboardEntry,
    _trove: typeof(Trove.new()),
}
export type LeaderboardRow = typeof(setmetatable({} :: self, LeaderboardRow))

-- // Constructor
function LeaderboardRow.new(
    template: Frame, 
    data: LeaderboardEntry, 
    parent: ScrollingFrame, 
    index: number,
    playerCache: {[number]: PlayerCacheEntry}
): LeaderboardRow
    assert(typeof(template) == "Instance" and template:IsA("Frame"), "LeaderboardRow requires a valid Frame template")
    assert(typeof(data) == "table" and type(data.userId) == "number", "LeaderboardRow requires valid LeaderboardEntry data")
    assert(typeof(parent) == "Instance" and parent:IsA("ScrollingFrame"), "LeaderboardRow requires a ScrollingFrame parent")

    local self = setmetatable({} :: any, LeaderboardRow)
    self._trove = Trove.new()
    self.Data = data

    self.Instance = template:Clone()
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

    self:ApplyStyling(rankLbl, nameLbl, scoreLbl)
    self:LoadPlayerIdentity(index, playerCache, nameLbl, avatarImg, inServerPlayer)

    self.Instance.Parent = parent
    self._trove:Add(self.Instance)

    return self
end

-- // Methods
function LeaderboardRow.ApplyStyling(self: LeaderboardRow, rankLbl: TextLabel, nameLbl: TextLabel, scoreLbl: TextLabel)
    local isLocalPlayer = (self.Data.userId == Players.LocalPlayer.UserId)
    
    self.Instance.BackgroundColor3 = isLocalPlayer and Color3.fromRGB(45, 60, 80) or Color3.fromRGB(30, 35, 45)
    
    local highlight = self.Instance:FindFirstChild("LocalHighlight") :: UIStroke?
    if isLocalPlayer and not highlight then
        highlight = Instance.new("UIStroke")
        highlight.Name = "LocalHighlight"
        highlight.Color = Color3.fromRGB(0, 220, 255)
        highlight.Thickness = 2.0
        highlight.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        highlight.Parent = self.Instance
    end
    
    if highlight then
        highlight.Enabled = isLocalPlayer
    end

    if self.Data.rank == 1 then
        rankLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
    elseif self.Data.rank == 2 then
        rankLbl.TextColor3 = Color3.fromRGB(220, 225, 230)
    elseif self.Data.rank == 3 then
        rankLbl.TextColor3 = Color3.fromRGB(210, 140, 70)
    else
        rankLbl.TextColor3 = Color3.fromRGB(180, 190, 200)
    end
end

function LeaderboardRow.LoadPlayerIdentity(
    self: LeaderboardRow, 
    index: number, 
    playerCache: {[number]: PlayerCacheEntry}, 
    nameLbl: TextLabel, 
    avatarImg: ImageLabel,
    inServerPlayer: Player?
)
    local cached = playerCache[self.Data.userId]
    if cached then
        nameLbl.Text = cached.name
        avatarImg.Image = cached.thumb
        return
    end

    task.spawn(function()
        task.wait((index - 1) * 0.04)

        local username = inServerPlayer and inServerPlayer.Name or (self.Data.mockName or ("Player_" .. tostring(self.Data.userId)))
        if not (inServerPlayer or self.Data.mockName) then
            local successName, resultName = pcall(function()
                return Players:GetNameFromUserIdAsync(self.Data.userId)
            end)
            username = (successName and resultName) and resultName or username
        end

        local thumbUrl = "rbxasset://textures/ui/GuiImagePlaceholder.png"
        local successThumb, content, isReady = pcall(function()
            return Players:GetUserThumbnailAsync(
                self.Data.userId,
                Enum.ThumbnailType.HeadShot,
                Enum.ThumbnailSize.Size150x150
            )
        end)
        
        thumbUrl = (successThumb and isReady and content) and content or thumbUrl

        playerCache[self.Data.userId] = {
            name = username,
            thumb = thumbUrl
        }

        if self.Instance and self.Instance.Parent then
            nameLbl.Text = username
            avatarImg.Image = thumbUrl
        end
    end)
end

function LeaderboardRow.Destroy(self: LeaderboardRow)
    self._trove:Clean()
end

return LeaderboardRow