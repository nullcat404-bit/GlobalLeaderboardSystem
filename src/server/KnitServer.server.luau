--!strict
-- // Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)

-- // Core Initialization
for _, service in ipairs(ServerScriptService.Services:GetChildren()) do
    if service:IsA("ModuleScript") then
        require(service)
    end
end

Knit.Start():catch(warn)