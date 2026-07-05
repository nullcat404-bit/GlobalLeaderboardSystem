--!strict
-- // Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)

-- // Classes
local LeaderboardRowClass = require(Players.LocalPlayer.PlayerScripts.Classes.LeaderboardRow)

-- // Types
type LeaderboardEntry = LeaderboardRowClass.LeaderboardEntry
type PlayerCacheEntry = LeaderboardRowClass.PlayerCacheEntry

-- // Controller Definition
local LeaderboardUIController = {
    Name = "LeaderboardUIController",
    _playerCache = {} :: {[number]: PlayerCacheEntry},
}

-- // Internal Helper
function LeaderboardUIController:ResolveLeaderboardSurface(): (ScrollingFrame?, Frame?)
    local boardModel = workspace:FindFirstChild("GlobalLeaderboard") or workspace:WaitForChild("GlobalLeaderboard", 5)
    if not boardModel then return nil, nil end

    local screenPart = boardModel:FindFirstChild("Screen")
    local surfaceGui = screenPart and screenPart:FindFirstChild("LeaderboardGui")
    local mainFrame = surfaceGui and surfaceGui:FindFirstChild("MainFrame")
    local scrollingFrame = (mainFrame and mainFrame:FindFirstChild("ScrollingFrame")) :: ScrollingFrame?

    local assetsFolder = ReplicatedStorage:FindFirstChild("Assets") or ReplicatedStorage:WaitForChild("Assets", 5)
    local uiFolder = assetsFolder and (assetsFolder:FindFirstChild("UI") or assetsFolder:WaitForChild("UI", 5))
    local template = (uiFolder and uiFolder:FindFirstChild("LeaderboardRowTemplate")) :: Frame?

    if scrollingFrame then
        local layout = scrollingFrame:FindFirstChildWhichIsA("UIListLayout")
        if layout then
            layout.SortOrder = Enum.SortOrder.LayoutOrder
        end

        local legacyTemplate = scrollingFrame:FindFirstChild("Template") or (surfaceGui and surfaceGui:FindFirstChild("Template"))
        if legacyTemplate and template then
            legacyTemplate:Destroy()
        elseif not template then
            template = legacyTemplate :: Frame?
        end
    end

    return scrollingFrame, template
end

-- // Methods
function LeaderboardUIController:RenderBoard(boardData: {LeaderboardEntry})
    task.spawn(function()
        local scrollingFrame, template = self:ResolveLeaderboardSurface()
        if not (scrollingFrame and template) then return end

        self._rowsTrove:Clean()

        for index, data in ipairs(boardData) do
            local row = LeaderboardRowClass.new(template, data, scrollingFrame, index, self._playerCache)
            self._rowsTrove:Add(row)
        end
    end)
end

-- // Knit Lifecycle
function LeaderboardUIController:KnitStart()
    local LeaderboardService = Knit.GetService("LeaderboardService")

    LeaderboardService:GetCachedBoard():andThen(function(data: {LeaderboardEntry})
        self:RenderBoard(data)
    end)

    LeaderboardService.BoardUpdated:Connect(function(data: {LeaderboardEntry})
        self:RenderBoard(data)
    end)
end

function LeaderboardUIController:KnitInit()
    self._rowsTrove = Trove.new()
end

Knit.CreateController(LeaderboardUIController)
return LeaderboardUIController