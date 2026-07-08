local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local chams = {}
local nameTags = {}
local Settings = {
    ChamsEnabled = true,
    FillColor = Color3.fromRGB(255, 0, 0),
    FillTransparency = 0.3,
    OutlineColor = Color3.fromRGB(255, 255, 255),
    OutlineTransparency = 0.2,
    NamesEnabled = true,
    NameSize = 20,
    NameColor = Color3.fromRGB(255, 255, 255),
}

local function createNameTag(player)
    if not Settings.NamesEnabled then return end
    local char = player.Character
    if not char or not char:FindFirstChild("Head") then return end
    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = char.Head
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = player.Name
    label.TextColor3 = Settings.NameColor
    label.TextSize = Settings.NameSize
    label.Font = Enum.Font.GothamBold
    label.TextStrokeTransparency = 0.5
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.Parent = billboard
    nameTags[player] = billboard
    return billboard
end

local function createChams(player)
    if not Settings.ChamsEnabled then return end
    if player == LocalPlayer then return end
    local char = player.Character
    if not char then return end
    if chams[player] then
        chams[player]:Destroy()
        chams[player] = nil
    end
    local highlight = Instance.new("Highlight")
    highlight.FillColor = Settings.FillColor
    highlight.FillTransparency = Settings.FillTransparency
    highlight.OutlineColor = Settings.OutlineColor
    highlight.OutlineTransparency = Settings.OutlineTransparency
    highlight.Adornee = char
    highlight.Parent = char
    chams[player] = highlight
end

local function removePlayer(player)
    if chams[player] then
        chams[player]:Destroy()
        chams[player] = nil
    end
    if nameTags[player] then
        nameTags[player]:Destroy()
        nameTags[player] = nil
    end
end

local function onCharacterAdded(player, char)
    removePlayer(player)
    createChams(player)
    createNameTag(player)
end

local function setupPlayer(player)
    if player == LocalPlayer then return end
    player.CharacterAdded:Connect(function(char)
        onCharacterAdded(player, char)
    end)
    if player.Character then
        onCharacterAdded(player, player.Character)
    end
end

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(removePlayer)

for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end
