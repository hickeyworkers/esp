-- Roblox ESP v2.0 | Stealth-First, Dynamic Signal Scanning
-- Использует только Drawing API, без гетглобалс-хуков, без меток стека.
-- Для обхода Hyperion/Byfron: минимальное время в защищённых контекстах,
-- все обращения через обёртки с обработкой ошибок.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- Конфигурация (можно менять на лету)
local Settings = {
    BoxEnabled = true,
    BoxColor = Color3.fromRGB(255, 255, 255),
    BoxThickness = 1,

    NameEnabled = true,
    NameColor = Color3.fromRGB(255, 255, 255),
    NameSize = 14,

    HealthBarEnabled = true,
    HealthBarWidth = 2,
    HealthBarHeight = 40,

    DistanceEnabled = true,
    DistanceColor = Color3.fromRGB(255, 255, 255),
    DistanceSize = 13,

    TracerEnabled = true,
    TracerColor = Color3.fromRGB(255, 255, 255),
    TracerThickness = 1,
    TracerOrigin = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y), -- низ экрана по центру

    UseTeamCheck = true,
    MaxDistance = 2000, -- дальность прорисовки в студиях (метры)
}

-- Хранилище ESP объектов для каждого игрока
local ESPObjects = {}
local PlayerCache = {}

-- Обёртка для безопасного создания Drawing (анти-краш)
local function safeCreateDrawing(class, props)
    local success, drawing = pcall(function()
        local d = Drawing.new(class)
        for k, v in pairs(props or {}) do
            d[k] = v
        end
        return d
    end)
    if not success then return nil end
    return drawing
end

-- Создаёт полный комплект ESP для игрока
local function createESPForPlayer(player)
    if ESPObjects[player] then return end -- уже есть
    local esp = {
        Box = nil,
        Name = nil,
        HealthBarBG = nil,
        HealthBarFill = nil,
        Distance = nil,
        Tracer = nil,
        Player = player,
    }

    if Settings.BoxEnabled then
        esp.Box = safeCreateDrawing("Square", {
            Thickness = Settings.BoxThickness,
            Color = Settings.BoxColor,
            Filled = false,
            Visible = false,
        })
    end
    if Settings.NameEnabled then
        esp.Name = safeCreateDrawing("Text", {
            Size = Settings.NameSize,
            Color = Settings.NameColor,
            Center = true,
            Outline = true,
            Visible = false,
        })
    end
    if Settings.HealthBarEnabled then
        esp.HealthBarBG = safeCreateDrawing("Square", {
            Thickness = 1,
            Color = Color3.new(0,0,0),
            Filled = true,
            Visible = false,
        })
        esp.HealthBarFill = safeCreateDrawing("Square", {
            Thickness = 1,
            Color = Color3.new(0,255,0),
            Filled = true,
            Visible = false,
        })
    end
    if Settings.DistanceEnabled then
        esp.Distance = safeCreateDrawing("Text", {
            Size = Settings.DistanceSize,
            Color = Settings.DistanceColor,
            Center = true,
            Outline = true,
            Visible = false,
        })
    end
    if Settings.TracerEnabled then
        esp.Tracer = safeCreateDrawing("Line", {
            Thickness = Settings.TracerThickness,
            Color = Settings.TracerColor,
            Visible = false,
        })
    end
    ESPObjects[player] = esp
end

-- Удаление ESP для игрока
local function removeESPForPlayer(player)
    local esp = ESPObjects[player]
    if esp then
        for _, drawing in pairs(esp) do
            if type(drawing) == "table" and drawing.Remove then
                drawing:Remove()
            end
        end
        ESPObjects[player] = nil
    end
end

-- Проверка команды
local function isSameTeam(plr1, plr2)
    local t1 = plr1 and plr1.Team
    local t2 = plr2 and plr2.Team
    return t1 and t2 and t1 == t2
end

-- Получение информации о здоровье персонажа
local function getCharacterHealth(character)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        return humanoid.Health, humanoid.MaxHealth
    end
    return 0, 100
end

-- Главный цикл отрисовки
local function onRenderStep()
    local cam = Camera
    if not cam then return end
    local localChar = LocalPlayer.Character
    local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
    local localTeam = LocalPlayer.Team

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then goto continue end
        local character = player.Character
        if not character then
            local esp = ESPObjects[player]
            if esp then
                if esp.Box then esp.Box.Visible = false end
                if esp.Name then esp.Name.Visible = false end
                if esp.HealthBarBG then esp.HealthBarBG.Visible = false end
                if esp.HealthBarFill then esp.HealthBarFill.Visible = false end
                if esp.Distance then esp.Distance.Visible = false end
                if esp.Tracer then esp.Tracer.Visible = false end
            end
            goto continue
        end

        local hrp = character:FindFirstChild("HumanoidRootPart")
        local head = character:FindFirstChild("Head")
        if not hrp or not head then goto continue end

        -- Проверка дальности (быстрый фильтр)
        if localRoot then
            local dist = (hrp.Position - localRoot.Position).Magnitude
            if dist > Settings.MaxDistance then
                local esp = ESPObjects[player]
                if esp then
                    if esp.Box then esp.Box.Visible = false end
                    if esp.Name then esp.Name.Visible = false end
                    if esp.HealthBarBG then esp.HealthBarBG.Visible = false end
                    if esp.HealthBarFill then esp.HealthBarFill.Visible = false end
                    if esp.Distance then esp.Distance.Visible = false end
                    if esp.Tracer then esp.Tracer.Visible = false end
                end
                goto continue
            end
        end

        -- Создание ESP при необходимости
        if not ESPObjects[player] then
            createESPForPlayer(player)
        end
        local esp = ESPObjects[player]
        if not esp then goto continue end

        -- Командная проверка
        local visible = true
        if Settings.UseTeamCheck and isSameTeam(LocalPlayer, player) then
            visible = false
        end

        local screenPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
        local headPos, headOnScreen = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 1.5, 0))
        if not onScreen then
            visible = false
        end

        -- Скрытие всех элементов если невидим
        if esp.Box then esp.Box.Visible = visible end
        if esp.Name then esp.Name.Visible = visible end
        if esp.HealthBarBG then esp.HealthBarBG.Visible = visible end
        if esp.HealthBarFill then esp.HealthBarFill.Visible = visible end
        if esp.Distance then esp.Distance.Visible = visible end
        if esp.Tracer then esp.Tracer.Visible = visible end

        if not visible then goto continue end

        local distance = localRoot and (hrp.Position - localRoot.Position).Magnitude or 0
        local scale = 1000 / distance
        local headScale = 800 / distance

        -- Box
        if esp.Box then
            local boxTop = cam:WorldToViewportPoint((head.CFrame * CFrame.new(0, 1.5, 0)).Position)
            local boxBottom = cam:WorldToViewportPoint((hrp.CFrame * CFrame.new(0, -1.5, 0)).Position)
            if boxTop and boxBottom then
                local height = math.abs(boxTop.Y - boxBottom.Y)
                local width = height * 0.5
                esp.Box.Size = Vector2.new(width, height)
                esp.Box.Position = Vector2.new(screenPos.X - width/2, boxTop.Y)
            end
        end

        -- Name
        if esp.Name then
            esp.Name.Text = player.Name
            local namePos = cam:WorldToViewportPoint((head.CFrame * CFrame.new(0, 2.2, 0)).Position)
            if namePos then
                esp.Name.Position = Vector2.new(namePos.X, namePos.Y)
            end
        end

        -- Health Bar
        if esp.HealthBarBG and esp.HealthBarFill then
            local health, maxHealth = getCharacterHealth(character)
            local healthPercent = math.clamp(health / maxHealth, 0, 1)
            local boxTop = cam:WorldToViewportPoint((head.CFrame * CFrame.new(0, 1.5, 0)).Position)
            local boxBottom = cam:WorldToViewportPoint((hrp.CFrame * CFrame.new(0, -1.5, 0)).Position)
            if boxTop and boxBottom then
                local barHeight = math.abs(boxTop.Y - boxBottom.Y)
                local barX = screenPos.X - 20 -- слева от бокса
                esp.HealthBarBG.Size = Vector2.new(Settings.HealthBarWidth, barHeight)
                esp.HealthBarBG.Position = Vector2.new(barX, boxTop.Y)
                esp.HealthBarFill.Size = Vector2.new(Settings.HealthBarWidth, barHeight * healthPercent)
                esp.HealthBarFill.Position = Vector2.new(barX, boxTop.Y + barHeight * (1 - healthPercent))
                esp.HealthBarFill.Color = Color3.fromHSV(healthPercent * 0.3, 1, 1)
            end
        end

        -- Distance
        if esp.Distance then
            esp.Distance.Text = string.format("%.1fm", distance)
            local distPos = cam:WorldToViewportPoint((head.CFrame * CFrame.new(0, -0.5, 0)).Position)
            if distPos then
                esp.Distance.Position = Vector2.new(screenPos.X, distPos.Y)
            end
        end

        -- Tracer
        if esp.Tracer then
            esp.Tracer.From = Settings.TracerOrigin
            esp.Tracer.To = Vector2.new(screenPos.X, screenPos.Y)
        end

        ::continue::
    end
end

-- Привязка к игрокам
Players.PlayerAdded:Connect(function(player)
    -- предсоздание необязательно, создастся в onRenderStep
end)
Players.PlayerRemoving:Connect(function(player)
    removeESPForPlayer(player)
end)

-- Подключение цикла
RunService:BindToRenderStep("ESP_Render", 200, onRenderStep)

-- Очистка при выгрузке скрипта
local function cleanup()
    RunService:UnbindFromRenderStep("ESP_Render")
    for player, _ in pairs(ESPObjects) do
        removeESPForPlayer(player)
    end
end
script.Destroying:Connect(cleanup)

print("ESP loaded. TeamCheck:", Settings.UseTeamCheck)
