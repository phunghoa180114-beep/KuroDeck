
-- KuroDeck Launcher: chọn PvP hoặc Farm, rồi tải script tương ứng từ GitHub.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

-- GITHUB SCRIPT URLS
local SCRIPT_URLS = {
    PvP = "https://raw.githubusercontent.com/phunghoa180114-beep/KuroDeck_pvp/refs/heads/main/kurodeck_pvp.lua",
    Farm = "https://raw.githubusercontent.com/phunghoa180114-beep/KuroDeck_farm/refs/heads/main/kurodeck_farm.lua",
}

local MENU_BG_IMAGE_ID = "rbxassetid://95162088913233"
local MINI_ICON_ID = "rbxassetid://95610511215680"
local INTRO = 1.5

-- ICON RIÊNG
local ICONS = {
    PvP = "rbxassetid://86891051495388",
    Farm = "rbxassetid://109096306431780",
}

local player = Players.LocalPlayer or Players.PlayerAdded:Wait()
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("KuroDeckLauncher")
if old then old:Destroy() end

local function toRawUrl(url)
    url = url:match("^%s*(.-)%s*$")
    local repo, path = url:match("^https://github%.com/([^/]+/[^/]+)/blob/(.+)$")
    if repo then
        return "https://raw.githubusercontent.com/" .. repo .. "/" .. (path:gsub("%?.*$", ""))
    end
    return url
end

local function tween(object, seconds, goal, style, direction)
    local t = TweenService:Create(
        object,
        TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out),
        goal
    )
    t:Play()
    return t
end

local function make(class, parent, properties)
    local object = Instance.new(class)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function round(object, radius)
    make("UICorner", object, {
        CornerRadius = UDim.new(0, radius)
    })
end

local gui = make("ScreenGui", playerGui, {
    Name = "KuroDeckLauncher",
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    DisplayOrder = 2500,
})

-- BACKGROUND
local backdrop = make("ImageButton", gui, {
    Size = UDim2.fromScale(1, 1),
    Image = MENU_BG_IMAGE_ID,
    ScaleType = Enum.ScaleType.Crop,
    BackgroundColor3 = Color3.fromRGB(8, 6, 18),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Modal = true,
    ImageTransparency = 1,
    BackgroundTransparency = 1,
})

local shade = make("Frame", backdrop, {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(8, 6, 18),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})

tween(backdrop, 0.6, {
    ImageTransparency = 0,
    BackgroundTransparency = 0
})

tween(shade, 0.6, {
    BackgroundTransparency = 0.45
})

-- TITLE
local title = make("TextLabel", backdrop, {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, -0.1),
    Size = UDim2.fromScale(0.6, 0.09),
    BackgroundTransparency = 1,
    Text = "K U R O D E C K",
    Font = Enum.Font.GothamBlack,
    TextScaled = true,
    TextColor3 = Color3.new(1, 1, 1),
    ZIndex = 3,
})

local titleGradient = make("UIGradient", title, {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 65, 155)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(65, 195, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 235, 30)),
    }),
    Offset = Vector2.new(-0.3, 0),
})

TweenService:Create(
    titleGradient,
    TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
    {Offset = Vector2.new(0.3, 0)}
):Play()

task.delay(INTRO - 0.4, function()
    if title.Parent then
        tween(title, 0.8, {
            Position = UDim2.fromScale(0.5, 0.11)
        }, Enum.EasingStyle.Back)
    end
end)

-- STATUS
local status = make("TextLabel", backdrop, {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.94),
    Size = UDim2.fromScale(0.8, 0.045),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextScaled = true,
    ZIndex = 3,
    TextColor3 = Color3.fromRGB(190, 220, 255),
    Text = "Chọn chế độ, " .. tostring(player.DisplayName),
})

-- CLOSE
local close = make("TextButton", backdrop, {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -20, 0, 20),
    Size = UDim2.fromOffset(40, 40),
    BackgroundColor3 = Color3.fromRGB(214, 58, 86),
    Text = "X",
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    TextColor3 = Color3.new(1, 1, 1),
    ZIndex = 10,
})

round(close, 12)

close.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

-- INTRO EFFECTS
local PALETTE = {
    Color3.fromRGB(255, 65, 155),
    Color3.fromRGB(65, 195, 255),
    Color3.fromRGB(255, 235, 30),
    Color3.fromRGB(150, 100, 255)
}

local random = Random.new()

local function dot(size, position, color, z)
    local d = make("Frame", backdrop, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(size, size),
        Position = position,
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        ZIndex = z or 2,
    })
    round(d, 100)
    return d
end

for i = 1, 26 do
    local x = random:NextNumber()
    local d = dot(
        random:NextInteger(2, 6),
        UDim2.fromScale(x, 1.05),
        PALETTE[i % #PALETTE + 1],
        2
    )

    d.BackgroundTransparency = 0.2

    task.delay(INTRO + i * 0.18, function()
        if d.Parent then
            TweenService:Create(
                d,
                TweenInfo.new(
                    random:NextNumber(4, 9),
                    Enum.EasingStyle.Linear,
                    Enum.EasingDirection.Out,
                    -1
                ),
                {
                    Position = UDim2.fromScale(
                        x + random:NextNumber(-0.1, 0.1),
                        -0.05
                    ),
                    BackgroundTransparency = 1
                }
            ):Play()
        end
    end)
end

task.spawn(function()
    local sparks = {}

    for i = 1, 60 do
        local angle = random:NextNumber(0, math.pi * 2)

        local d = dot(
            random:NextInteger(3, 9),
            UDim2.fromScale(
                0.5 + math.cos(angle) * 0.8,
                0.5 + math.sin(angle) * 0.8
            ),
            PALETTE[i % #PALETTE + 1],
            20
        )

        tween(
            d,
            random:NextNumber(0.6, 0.95),
            {
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(2, 2)
            },
            Enum.EasingStyle.Quart,
            Enum.EasingDirection.In
        )

        sparks[i] = d
    end

    task.wait(0.95)

    if not gui.Parent then return end

    for _, d in ipairs(sparks) do
        d:Destroy()
    end

    local core = dot(
        10,
        UDim2.fromScale(0.5, 0.5),
        Color3.new(1, 1, 1),
        21
    )

    tween(core, 0.6, {
        Size = UDim2.fromOffset(900, 900),
        BackgroundTransparency = 1
    })

    for i = 1, 3 do
        local ring = dot(
            20,
            UDim2.fromScale(0.5, 0.5),
            Color3.new(1, 1, 1),
            20
        )

        ring.BackgroundTransparency = 1

        local edge = make("UIStroke", ring, {
            Color = PALETTE[i],
            Thickness = 8
        })

        tween(ring, 0.7 + i * 0.2, {
            Size = UDim2.fromOffset(500 + i * 350, 500 + i * 350)
        })

        tween(edge, 0.7 + i * 0.2, {
            Transparency = 1,
            Thickness = 1
        })

        task.delay(2, function()
            ring:Destroy()
        end)

        task.wait(0.1)
    end

    core:Destroy()
end)

-- SCRIPT LOADER
local busy = false
local cards = {}

local function run(key, card)
    if busy then return end

    local url = SCRIPT_URLS[key]

    if url == "" then
        status.Text = "Chưa có link " .. key
        return
    end

    busy = true
    status.Text = "Đang tải " .. key .. "..."

    task.spawn(function()
        local ok, source = pcall(function()
            return game:HttpGet(toRawUrl(url))
        end)

        local chunk, problem = nil, nil

        if not ok then
            problem = "Tải lỗi: " .. tostring(source)

        elseif source:match("^%s*<") or source:match("^404") then
            problem = "Link không trả về code Lua"

        else
            chunk, problem = loadstring(source, "kurodeck_" .. key)
        end

        if not chunk then
            status.Text = tostring(problem)
            busy = false
            return
        end

        for _, other in pairs(cards) do
            tween(other.scale, 0.45, {
                Scale = other == card and 1.5 or 0
            })
        end

        tween(shade, 0.45, {
            BackgroundTransparency = 0
        }).Completed:Wait()

        gui:Destroy()

        local ran, err = pcall(chunk)

        if not ran then
            warn("[kurodeck launcher] " .. key .. " lỗi:", err)
        end
    end)
end

-- CARD CREATOR
local function makeCard(key, heading, description, accent, x, delaySeconds)

    local hit = make("TextButton", backdrop, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(x, 0.54),
        Size = UDim2.fromScale(0.36, 0.64),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 4,
    })

    local card = make("Frame", hit, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 1.9),
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = Color3.fromRGB(22, 16, 40),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ZIndex = 4,
    })

    round(card, 28)

    local scale = make("UIScale", card, {})

    local stroke = make("UIStroke", card, {
        Color = accent,
        Thickness = 2,
        Transparency = 0.45
    })

    make("UIGradient", card, {
        Rotation = 90,
        Color = ColorSequence.new(
            Color3.new(1, 1, 1),
            accent:Lerp(Color3.new(0, 0, 0), 0.35)
        )
    })

    -- ICON PVP / FARM
    local icon = make("ImageLabel", card, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.3),
        Size = UDim2.fromScale(0.5, 0.4),
        BackgroundTransparency = 1,
        Image = ICONS[key],
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 5,
    })

    round(icon, 100)

    -- ICON WAVES
    for i = 0, 1 do
        local wave = make("Frame", card, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.3),
            Size = UDim2.fromOffset(60, 60),
            BackgroundTransparency = 1,
            ZIndex = 4,
        })

        round(wave, 500)

        local edge = make("UIStroke", wave, {
            Color = accent,
            Thickness = 3,
            Transparency = 0.2
        })

        task.delay(INTRO + delaySeconds + 0.8 + i * 1.1, function()
            if not wave.Parent then return end

            local info = TweenInfo.new(
                2.2,
                Enum.EasingStyle.Quad,
                Enum.EasingDirection.Out,
                -1
            )

            TweenService:Create(wave, info, {
                Size = UDim2.fromOffset(240, 240)
            }):Play()

            TweenService:Create(edge, info, {
                Transparency = 1
            }):Play()
        end)
    end

    make("TextLabel", card, {
        Position = UDim2.fromScale(0.08, 0.56),
        Size = UDim2.fromScale(0.84, 0.16),
        BackgroundTransparency = 1,
        Text = heading,
        Font = Enum.Font.GothamBlack,
        TextScaled = true,
        TextColor3 = Color3.new(1, 1, 1),
        ZIndex = 5,
    })

    make("TextLabel", card, {
        Position = UDim2.fromScale(0.1, 0.75),
        Size = UDim2.fromScale(0.8, 0.14),
        BackgroundTransparency = 1,
        Text = description,
        Font = Enum.Font.Gotham,
        TextScaled = true,
        TextWrapped = true,
        TextColor3 = Color3.fromRGB(225, 230, 255),
        ZIndex = 5,
    })

    -- SHINE EFFECT
    local shine = make("Frame", card, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 6,
    })

    round(shine, 28)

    local sweep = make("UIGradient", shine, {
        Rotation = 25,
        Offset = Vector2.new(-1, 0),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.42, 1),
            NumberSequenceKeypoint.new(0.5, 0.75),
            NumberSequenceKeypoint.new(0.58, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    })

    local halo = make("UIGradient", stroke, {
        Color = ColorSequence.new(accent, Color3.new(1, 1, 1))
    })

    TweenService:Create(
        halo,
        TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
        {Rotation = 360}
    ):Play()

    local entry = {
        scale = scale
    }

    cards[key] = entry

    local function focus(on)
        if busy then return end

        hit.ZIndex = on and 6 or 4

        if on then
            sweep.Offset = Vector2.new(-1, 0)
            tween(sweep, 0.8, {
                Offset = Vector2.new(1, 0)
            }, Enum.EasingStyle.Sine)
        end

        tween(card, 0.35, {
            Position = UDim2.new(0.5, 0, 0.5, on and -24 or 0),
            BackgroundTransparency = on and 0 or 0.12
        })

        tween(scale, 0.35, {
            Scale = on and 1.09 or 1
        }, Enum.EasingStyle.Back)

        tween(stroke, 0.25, {
            Thickness = on and 5 or 2,
            Transparency = on and 0 or 0.45
        })

        tween(icon, 0.35, {
            Size = on and UDim2.fromScale(0.58, 0.46) or UDim2.fromScale(0.5, 0.4)
        })
    end

    hit.MouseEnter:Connect(function()
        focus(true)
    end)

    hit.MouseLeave:Connect(function()
        focus(false)
    end)

    hit.MouseButton1Down:Connect(function()
        focus(true)
    end)

    hit.MouseButton1Click:Connect(function()
        run(key, entry)
    end)

    task.delay(INTRO + delaySeconds, function()
        if card.Parent then
            tween(card, 0.8, {
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(1, 1)
            }, Enum.EasingStyle.Back)
        end
    end)
end

-- CREATE CARDS
makeCard(
    "PvP",
    "PVP",
    "Aim, Soru aim, ESP, di chuyển",
    Color3.fromRGB(255, 65, 125),
    0.29,
    0.2
)

makeCard(
    "Farm",
    "FARM",
    "Level, boss, raid, trái, sự kiện biển",
    Color3.fromRGB(45, 200, 255),
    0.71,
    0.35
)
