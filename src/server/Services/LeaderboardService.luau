--!strict
-- // Services
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)

-- // DataStore Initialization
local CoinsLeaderboard = DataStoreService:GetOrderedDataStore("GlobalCoinsLeaderboard_V2")

-- // Types
export type LeaderboardEntry = {
    userId: number,
    score: number,
    rank: number,
    mockName: string?
}

-- // Service Definition
local LeaderboardService = Knit.CreateService {
    Name = "LeaderboardService",
    Client = {
        BoardUpdated = Knit.CreateSignal(),
    },
    _updateInterval = 45,
    _cachedBoard = {} :: {LeaderboardEntry},
}

local DataService

-- // Internal Methods
function LeaderboardService:EnsureGiantBoardSetup()
    task.spawn(function()
        local boardModel = workspace:WaitForChild("GlobalLeaderboard", 15) :: Model?
        if not boardModel then return end

        if not boardModel:GetAttribute("_SetupDone") then
            boardModel:SetAttribute("_SetupDone", true)

            if boardModel:GetScale() < 2.0 then
                boardModel:ScaleTo(3.2)
            end
            boardModel:PivotTo(boardModel:GetPivot() * CFrame.Angles(0, math.pi, 0))

            local boxCFrame, boxSize = boardModel:GetBoundingBox()
            local lowestPointY = boxCFrame.Position.Y - (boxSize.Y / 2)

            local rayOrigin = Vector3.new(boxCFrame.Position.X, boxCFrame.Position.Y + 150, boxCFrame.Position.Z)
            local rayParams = RaycastParams.new()
            rayParams.FilterType = Enum.RaycastFilterType.Exclude
            rayParams.FilterDescendantsInstances = {boardModel}

            local floorY = 0.5
            local rayResult = workspace:Raycast(rayOrigin, Vector3.new(0, -500, 0), rayParams)
            if rayResult then
                floorY = rayResult.Position.Y
            end

            local correctionY = floorY - lowestPointY
            boardModel:PivotTo(boardModel:GetPivot() + Vector3.new(0, correctionY, 0))
        end
    end)
end

function LeaderboardService:_ensureMockRivals(targetList: {LeaderboardEntry})
    -- // Rich portfolio showcase developer roster simulating an active global server
    local mockRivals = {
        {userId = 1000001, mockName = "Builderman_Pro", score = 25000},
        {userId = 1000002, mockName = "Alice_Dev", score = 14500},
        {userId = 1000003, mockName = "Knit_Master", score = 8900},
        {userId = 1000004, mockName = "Luau_Arch", score = 5400},
        {userId = 1000005, mockName = "Voxel_Artist", score = 3200},
        {userId = 1000006, mockName = "Rojo_Sync", score = 2100},
        {userId = 1000007, mockName = "Studio_Legend", score = 1500},
        {userId = 1000008, mockName = "Bob_Studio", score = 950},
        {userId = 1000009, mockName = "Mesh_Builder", score = 620},
        {userId = 1000010, mockName = "Shader_Dev", score = 410},
        {userId = 1000011, mockName = "UI_Designer", score = 280},
        {userId = 1000012, mockName = "Charlie_VFX", score = 150},
        {userId = 1000013, mockName = "Sound_FX", score = 90},
        {userId = 1000014, mockName = "QA_Tester", score = 45}
    }

    for _, rival in ipairs(mockRivals) do
        local found = false
        for _, entry in ipairs(targetList) do
            if entry.userId == rival.userId then
                found = true
                break
            end
        end

        if not found then
            table.insert(targetList, {
                userId = rival.userId,
                score = rival.score,
                rank = 0,
                mockName = rival.mockName
            })
        end
    end
end

function LeaderboardService:_ensureActivePlayersInBoard(targetList: {LeaderboardEntry})
    for _, player in ipairs(Players:GetPlayers()) do
        local profile = DataService:GetProfile(player)
        local liveScore = profile and profile.Data.coins or 0

        local found = false
        for _, entry in ipairs(targetList) do
            if entry.userId == player.UserId then
                entry.score = liveScore
                found = true
                break
            end
        end

        if not found then
            table.insert(targetList, {
                userId = player.UserId,
                score = liveScore,
                rank = 0
            })
        end
    end
end

function LeaderboardService:_sortAndRankBoard(targetList: {LeaderboardEntry})
    table.sort(targetList, function(a, b)
        if a.score == b.score then
            return a.userId < b.userId
        end
        return a.score > b.score
    end)

    for idx, entry in ipairs(targetList) do
        entry.rank = idx
    end
end

-- // Methods
function LeaderboardService:UpdateLocalMemoryScore(player: Player, newCoins: number)
    self:_ensureMockRivals(self._cachedBoard)
    self:_ensureActivePlayersInBoard(self._cachedBoard)

    for _, entry in ipairs(self._cachedBoard) do
        if entry.userId == player.UserId then
            entry.score = newCoins
            break
        end
    end

    self:_sortAndRankBoard(self._cachedBoard)
    self.Client.BoardUpdated:FireAll(self._cachedBoard)
end

function LeaderboardService:SavePlayerToCloud(player: Player)
    local profile = DataService:GetProfile(player)
    if not profile then return end

    local coins = profile.Data.coins or 0
    pcall(function()
        CoinsLeaderboard:SetAsync(tostring(player.UserId), coins)
    end)
end

function LeaderboardService:RefreshBoard()
    for _, player in ipairs(Players:GetPlayers()) do
        self:SavePlayerToCloud(player)
    end

    local boardData: {LeaderboardEntry} = {}
    local success, pages = pcall(function()
        return CoinsLeaderboard:GetSortedAsync(false, 50)
    end)

    if success and pages then
        local topData = pages:GetCurrentPage()
        for _, data in ipairs(topData) do
            local userId = tonumber(data.key)
            if userId then
                table.insert(boardData, {
                    userId = userId,
                    score = data.value,
                    rank = 0
                })
            end
        end
    end

    self:_ensureMockRivals(boardData)
    self:_ensureActivePlayersInBoard(boardData)
    self:_sortAndRankBoard(boardData)

    while #boardData > 50 do
        table.remove(boardData)
    end

    self._cachedBoard = boardData
    self.Client.BoardUpdated:FireAll(boardData)
end

-- // Client Methods
function LeaderboardService.Client:GetCachedBoard(player: Player): {LeaderboardEntry}
    self.Server:_ensureMockRivals(self.Server._cachedBoard)
    self.Server:_ensureActivePlayersInBoard(self.Server._cachedBoard)
    self.Server:_sortAndRankBoard(self.Server._cachedBoard)
    return self.Server._cachedBoard
end

-- // Knit Lifecycle
function LeaderboardService:KnitStart()
    DataService = Knit.GetService("DataService")
    self:EnsureGiantBoardSetup()
    self:_ensureMockRivals(self._cachedBoard)

    local function onPlayerJoined(player: Player)
        self:_ensureMockRivals(self._cachedBoard)
        self:_ensureActivePlayersInBoard(self._cachedBoard)
        self:UpdateLocalMemoryScore(player, 0)

        task.spawn(function()
            local elapsed = 0
            while not DataService:GetProfile(player) and player:IsDescendantOf(Players) and elapsed < 10 do
                task.wait(0.2)
                elapsed += 0.2
            end

            if player:IsDescendantOf(Players) then
                self:SavePlayerToCloud(player)
                self:RefreshBoard()
            end
        end)
    end

    for _, player in ipairs(Players:GetPlayers()) do
        onPlayerJoined(player)
    end
    Players.PlayerAdded:Connect(onPlayerJoined)

    Players.PlayerRemoving:Connect(function(player)
        self:SavePlayerToCloud(player)
    end)

    task.spawn(function()
        while true do
            task.wait(self._updateInterval)
            self:RefreshBoard()
        end
    end)
end

return LeaderboardService