--!strict
-- // Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)

-- // Service Definition
local CoinSpawnerService = Knit.CreateService {
    Name = "CoinSpawnerService",
    Client = {},
    _activeCoins = 0,
    _maxCoins = 8,
}

-- // Methods
function CoinSpawnerService:SpawnCoin()
    if self._activeCoins >= self._maxCoins then return end
    self._activeCoins += 1

    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local models = assets and assets:FindFirstChild("Models")
    local template = models and models:FindFirstChild("Coin") :: MeshPart?
    if not template then return end

    local angle = math.random() * math.pi * 2
    local distance = math.random(10, 26)
    local spawnX = math.cos(angle) * distance
    local spawnZ = math.sin(angle) * distance

    local rayOrigin = Vector3.new(spawnX, 60, spawnZ)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    
    local hitFloorY = 0.5
    local rayResult = workspace:Raycast(rayOrigin, Vector3.new(0, -150, 0), rayParams)
    if rayResult then
        hitFloorY = rayResult.Position.Y
    end

    local baseHoverY = hitFloorY + 2.5
    local coin = template:Clone()
    coin.Name = "InteractiveCoin"
    coin.Anchored = true
    coin.CanCollide = false
    coin.CFrame = CFrame.new(spawnX, baseHoverY, spawnZ)
    coin.Parent = workspace

    local isAlive = true
    task.spawn(function()
        local elapsed = 0
        while isAlive and coin and coin.Parent do
            local dt = task.wait()
            elapsed += dt
            local bobOffset = math.sin(elapsed * 3.5) * 0.45
            coin.CFrame = CFrame.new(spawnX, baseHoverY + bobOffset, spawnZ) * CFrame.Angles(0, elapsed * 2.5, 0)
        end
    end)

    local debounce = false
    coin.Touched:Connect(function(otherPart)
        if debounce then return end
        local player = Players:GetPlayerFromCharacter(otherPart.Parent)
        if player then
            debounce = true
            isAlive = false
            self._activeCoins -= 1
            coin:Destroy()

            -- // Balanced physical collectible reward (+15 coins)
            local DataService = Knit.GetService("DataService")
            DataService:AddCoins(player, 15)
        end
    end)
end

-- // Knit Lifecycle
function CoinSpawnerService:KnitStart()
    -- // Dedicated physical coin spawn loop (every 7 seconds)
    task.spawn(function()
        while true do
            task.wait(7)
            self:SpawnCoin()
        end
    end)
end

return CoinSpawnerService