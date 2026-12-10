--// UI สไตล์ Linoria ภาษาไทย (ทำตามรูป)
--// ฟังก์ชันที่ใช้งานได้: Crosshair, Color Correction, Bloom, Gun/Hand Chams, Visualize LocalPlayer
--// (ทั้งหมดเป็นเอฟเฟกต์บนจอของตัวเองเท่านั้น)

local repo = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"

--// แก้ปัญหา "กดอะไรไม่ได้" บนมือถือ:
--// Linoria ดั้งเดิมรับแค่ MouseButton1 แต่การแตะจอเป็น Touch จึงกดไม่ติด
--// เลยแพตช์ซอร์สให้นับ Touch เป็นการคลิกด้วย (ก่อน loadstring)
local UIS = game:GetService("UserInputService")
local env = (getgenv and getgenv()) or _G
-- สีเคอร์เซอร์เมาส์ของ Linoria: ให้ซอร์สที่แพตช์แล้วมาอ่านสีจากตรงนี้
env.__DragonCursorValue = nil
env.__DragonCursorColor = function() return env.__DragonCursorValue end
-- เก็บนิ้วแต่ละนิ้วแยกกัน (เดิมใช้ตัวแปรเดียว นิ้วนึงยกแล้วอีกนิ้วถูกนับว่ายกด้วย ทำให้สไลเดอร์/ลากค้าง)
local activeTouches = {}
env.__DragonIsTouching = function()
    for input in pairs(activeTouches) do
        if input.UserInputState == Enum.UserInputState.End
            or input.UserInputState == Enum.UserInputState.Cancel then
            activeTouches[input] = nil
        else
            return true
        end
    end
    return false
end
UIS.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch then activeTouches[i] = true end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch then activeTouches[i] = nil end
end)

local function loadLinoria()
    local src = game:HttpGet(repo .. "Library.lua")
    local patched = src
    -- X.UserInputType == MouseButton1  ->  (… หรือ Touch)
    patched = patched:gsub("([%w_%.]+)%.UserInputType%s*==%s*Enum%.UserInputType%.MouseButton1", function(v)
        return "(" .. v .. ".UserInputType == Enum.UserInputType.MouseButton1 or "
            .. v .. ".UserInputType == Enum.UserInputType.Touch)"
    end)
    -- Linoria บางจุดใช้ InputObject.UserInputType โดยตรง
    patched = patched:gsub("([%w_%.]+)%.UserInputType%s*~=%s*Enum%.UserInputType%.MouseButton1", function(v)
        return "(" .. v .. ".UserInputType ~= Enum.UserInputType.MouseButton1 and "
            .. v .. ".UserInputType ~= Enum.UserInputType.Touch)"
    end)
    -- สไลเดอร์/ลากที่ใช้ IsMouseButtonPressed
    patched = patched:gsub("([%w_]+):IsMouseButtonPressed%(Enum%.UserInputType%.MouseButton1%)", function(v)
        return "(" .. v .. ":IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or getgenv().__DragonIsTouching())"
    end)
    -- ปิดระบบลากหน้าต่างของ Linoria เอง (มันชนกับระบบลากของเราจนหน้าต่างกระโดดไปมา)
    local removed
    patched, removed = patched:gsub("function Library:MakeDraggable%(Instance, Cutoff%)",
        "function Library:MakeDraggable(Instance, Cutoff) if true then return end")
    env.__DragonNativeDragRemoved = removed > 0
    -- เคอร์เซอร์เมาส์ของ Linoria (สามเหลี่ยม) ใช้สีเน้นเสมอ -> แพตช์ให้อ่านสีที่เราตั้ง
    local cursorPatched
    patched, cursorPatched = patched:gsub("Cursor%.Color%s*=%s*Library%.AccentColor", function()
        return "Cursor.Color = (getgenv().__DragonCursorColor and getgenv().__DragonCursorColor()) or Library.AccentColor"
    end)
    env.__DragonCursorPatched = cursorPatched > 0
    -- แก้ดรอปดาวน์ (เช่น ความเร็วบิน) ที่กดแล้วเปิดแวบเดียวแล้วปิดเอง เลือกไม่ทัน:
    -- Linoria เช็ก "แตะนอกรายการ" ด้วยระยะคงที่ แต่เราขยาย UI ด้วย UIScale เลยนับการแตะช่องเลือกเป็นแตะนอก
    -- แล้วปิดรายการทันที -> ห้ามปิดภายใน 0.35 วิหลังเปิด (แตะรายการ/แตะซ้ำหลังจากนั้นปิดได้ปกติ)
    local ddOpen, ddClose
    patched, ddOpen = patched:gsub("function%s+Dropdown:OpenDropdown%(%)",
        "function Dropdown:OpenDropdown() Dropdown.__openedAt = os.clock()")
    patched, ddClose = patched:gsub("function%s+Dropdown:CloseDropdown%(%)",
        "function Dropdown:CloseDropdown() if Dropdown.__openedAt and os.clock() - Dropdown.__openedAt < 0.35 then return end")
    env.__DragonDropdownPatched = ddOpen > 0 and ddClose > 0
    local fn = loadstring(patched)
    if not fn then fn = loadstring(src) end   -- ถ้าแพตช์พัง ใช้ของเดิม
    return fn()
end

local Library = loadLinoria()
if not env.__DragonDropdownPatched then
    task.defer(function()
        pcall(function() Library:Notify("แพตช์ดรอปดาวน์ไม่สำเร็จ (ซอร์สของ Linoria ต่างจากที่คาด) แจ้งผู้เขียนได้", 8) end)
    end)
end

local Toggles = getgenv().Toggles or Library.Toggles
local Options = getgenv().Options or Library.Options

local Players          = game:GetService("Players")
local Lighting         = game:GetService("Lighting")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

-- ฟอนต์ที่แสดงภาษาไทยได้
Library.Font = Enum.Font.SourceSans

--------------------------------------------------
-- หน้าต่างหลัก
--------------------------------------------------
local Window = Library:CreateWindow({
    Title = "DRAGON HUB",
    Center = true,
    AutoShow = false,
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

--------------------------------------------------
-- ขยายขนาด UI (ปรับตัวเลขได้ที่ UI_SCALE: 1 = ขนาดเดิม, 1.25 = ใหญ่ขึ้น)
--------------------------------------------------
local UI_SCALE = 1.7   -- ใหญ่สุดเท่าที่จอรับได้ (ปรับเพิ่ม/ลดได้ที่แท็บ การตั้งค่า)
local uiScale = 1
local scaleObj
do
    local holder = Window.Holder
    if holder then
        local vpY = workspace.CurrentCamera.ViewportSize.Y
        -- กันไม่ให้สูงเกินจอ (หน้าต่างเดิมสูงประมาณ 600)
        uiScale = math.clamp(math.min(UI_SCALE, (vpY - 40) / 600), 0.6, 2)
        local s = Instance.new("UIScale")
        s.Name = "DRAGON_Scale"
        s.Scale = uiScale
        s.Parent = holder
        scaleObj = s
        -- ให้ขยาย/ย่อจากกึ่งกลางจอ (ไม่งั้นหน้าต่างจะเลื่อนไปมุมขวาล่าง)
        holder.AnchorPoint = Vector2.new(0.5, 0.5)
        holder.Position = UDim2.fromScale(0.5, 0.5)
    end
end

local defaultScale = uiScale

--------------------------------------------------
-- ระบบลากย้ายหน้าต่าง (ปรับใหม่: มือถือ + เมาส์)
-- ติดตาม InputObject ที่เริ่มลากเท่านั้น ป้องกันนิ้วอื่นรบกวน
local DragAPI = { moveMode = false }
do
    local holder = Window.Holder
    if holder then
        local dragging, dragInput = false, nil
        local dragStart, startPosition
        local dragConns = {}

        local function locked()
            return Toggles.LockUI and Toggles.LockUI.Value
        end

        local function clampPosition()
            local camera = workspace.CurrentCamera
            if not camera then return end
            local viewport = camera.ViewportSize
            local p, sz = holder.AbsolutePosition, holder.AbsoluteSize
            local dx, dy = 0, 0

            if p.X < 0 then
                dx = -p.X
            elseif p.X + sz.X > viewport.X then
                dx = viewport.X - (p.X + sz.X)
            end
            if p.Y < 0 then
                dy = -p.Y
            elseif p.Y + math.min(sz.Y, 48) > viewport.Y then
                dy = viewport.Y - (p.Y + math.min(sz.Y, 48))
            end

            if dx ~= 0 or dy ~= 0 then
                holder.Position = UDim2.new(
                    holder.Position.X.Scale, holder.Position.X.Offset + dx,
                    holder.Position.Y.Scale, holder.Position.Y.Offset + dy
                )
            end
        end

        local function beginDrag(input)
            if locked() or dragging then return end
            local kind = input.UserInputType
            if kind ~= Enum.UserInputType.Touch
                and kind ~= Enum.UserInputType.MouseButton1 then return end

            dragging = true
            dragInput = input
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPosition = holder.Position
        end

        local function moveDrag(input)
            if not dragging or locked() then return end

            if dragInput.UserInputType == Enum.UserInputType.Touch then
                if input ~= dragInput then return end
            elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
                return
            end

            local current = Vector2.new(input.Position.X, input.Position.Y)
            local delta = current - dragStart
            holder.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
            )
            clampPosition()
        end

        local function endDrag(input)
            if not dragging then return end
            if input == dragInput
                or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
                    and input.UserInputType == Enum.UserInputType.MouseButton1) then
                dragging, dragInput, dragStart, startPosition = false, nil, nil, nil
            end
        end

        -- แตะ/กดลากที่แถบหัวหน้าต่าง
        local handle = Instance.new("TextButton")
        handle.Name = "DRAGON_DragHandle"
        handle.Size = UDim2.new(1, -52, 0, 30)
        handle.Position = UDim2.fromOffset(0, 0)
        handle.BackgroundTransparency = 1
        handle.Text = ""
        handle.AutoButtonColor = false
        handle.Active = true
        handle.Selectable = false
        handle.ZIndex = 50
        handle.Parent = holder
        table.insert(dragConns, handle.InputBegan:Connect(beginDrag))

        -- โหมดลากจากหน้าจอ (เปิดจากแท็บการตั้งค่า)
        table.insert(dragConns, UserInputService.InputBegan:Connect(function(input, processed)
            if DragAPI.moveMode and not processed then beginDrag(input) end
        end))
        table.insert(dragConns, UserInputService.InputChanged:Connect(moveDrag))
        table.insert(dragConns, UserInputService.InputEnded:Connect(endDrag))

        Library:OnUnload(function()
            for _, connection in ipairs(dragConns) do
                pcall(function() connection:Disconnect() end)
            end
            handle:Destroy()
        end)
    end
end

local Tabs = {
    Legit    = Window:AddTab("หน้าหลัก"),
    Help     = Window:AddTab("ช่วยเหลือ"),
    Teleport = Window:AddTab("เทเลพอร์ต"),
    Visuals  = Window:AddTab("ภาพ"),
    Rage     = Window:AddTab("นักฆ่า"),
    Misc     = Window:AddTab("เบ็ดเตล็ด"),
    Settings = Window:AddTab("การตั้งค่า"),
    Outfit   = Window:AddTab("การแต่งตัว"),
}

--------------------------------------------------
-- หัวข้อกล่อง (Groupbox) ตัวใหญ่
--  Linoria ทำหัวข้อกล่องเล็ก (ขนาด 14) จึงขยายตัวหนังสือหัวข้อเอง แล้วเว้นที่ว่างบนสุดของกล่อง
--  ให้รายการถัดลงมาไม่ชนกับหัวข้อ ต้องเรียกทันทีหลังสร้างกล่อง ก่อนใส่ปุ่มอื่น
--------------------------------------------------
local TITLE_SIZE = 26
local function bigTitle(box, name)
    pcall(function()
        for _, d in ipairs(box.BoxOuter:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text == name then
                d.TextSize = TITLE_SIZE
            end
        end
    end)
    box:AddBlank(12)
end

--------------------------------------------------
-- แท็บ ช่วยเหลือ : อุ้ม + วางที่เดิม + ชุบ ผู้เล่นที่ล้ม (เขียนใหม่)
--  ลำดับ: วาปไปหาคนล้ม -> สั่งอุ้มรัวๆ จนเกมยืนยัน -> วาปกลับจุดเดิมที่ยืนอยู่ -> สั่งวาง (StopHolding)
--         -> ยืนอยู่ใกล้ๆ ให้เกมชุบ (เกมชุบเองเมื่อผู้รอดชีวิตอยู่ในระยะ 10 studs) จนลุกขึ้นหรือหมดเวลา
--  คำสั่งที่เกมใช้จริง (จากโค้ดเกม ClientCarryHandler): "PickUpPlayer" อุ้ม (ต้องอยู่ห่างไม่เกิน 7), "StopHolding" วาง
--  ข้ามคนล้มที่มีนักฆ่าอยู่ใกล้ และถ้านักฆ่าเข้าใกล้ระหว่างรอชุบจะหยุดทันที
--------------------------------------------------
do
    local HelpRescueBox = Tabs.Help:AddLeftGroupbox("ช่วยเหลืออัตโนมัติ")
    bigTitle(HelpRescueBox, "ช่วยเหลืออัตโนมัติ")

    HelpRescueBox:AddToggle("AutoRescueCarry", {
        Text = "วาปไปอุ้มและชุบผู้เล่นที่ล้ม",
        Default = false,
    })

    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Network
    pcall(function()
        Network = require(ReplicatedStorage:WaitForChild("Load"))("Network")
    end)

    local KILLER_CLEAR_DISTANCE = 20   -- มีนักฆ่าอยู่ใกล้คนล้มเท่านี้ = ไม่ไปช่วย
    local STAND_OFFSET = 2.5           -- ยืนห่างคนล้มเท่านี้ตอนอุ้ม (เกมให้อุ้มได้ในระยะ 7)
    local REVIVE_TIMEOUT = 45          -- รอชุบนานสุด (วินาที)
    local rescueToken = 0
    local rescueBusy = false
    local cooldown = {}                -- [UserId] = เวลาที่ให้ลองใหม่ (กันวนซ้ำกับคนที่ช่วยไม่ได้)
    local lastNote = 0

    local function note(msg)
        if os.clock() - lastNote < 4 then return end
        lastNote = os.clock()
        pcall(function() Library:Notify(msg, 4) end)
    end

    local function teamOf(player)
        return player:GetAttribute("TeamID") or (player.Team and player.Team.Name)
    end

    local function livingRoot(player)
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if humanoid and root and humanoid.Health > 0 then
            return character, root
        end
    end

    local function killerNear(position, radius)
        for _, other in ipairs(Players:GetPlayers()) do
            if other ~= LocalPlayer and teamOf(other) == "Killer" then
                local _, kr = livingRoot(other)
                if kr and (kr.Position - position).Magnitude <= radius then
                    return true
                end
            end
        end
        return false
    end

    -- คนล้มที่ช่วยได้ ใกล้ตัวเราที่สุดก่อน
    local function findTarget(myPos)
        local best, bestDist
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer
                and teamOf(player) == "Survivor"
                and player:GetAttribute("Downed")
                and not player:GetAttribute("HeldByPlayer")
                and not player:GetAttribute("Escaped")
                and (cooldown[player.UserId] or 0) <= os.clock() then
                local _, root = livingRoot(player)
                if root and not killerNear(root.Position, KILLER_CLEAR_DISTANCE) then
                    local d = (root.Position - myPos).Magnitude
                    if not bestDist or d < bestDist then
                        best, bestDist = { player = player, root = root }, d
                    end
                end
            end
        end
        return best
    end

    local function moveTo(character, root, cf)
        if character.Parent and root.Parent then
            character:PivotTo(cf)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
    end

    local function attemptRescue(token)
        if rescueBusy or not Network
            or teamOf(LocalPlayer) ~= "Survivor"
            or LocalPlayer:GetAttribute("Downed")
            or LocalPlayer:GetAttribute("HoldingPlayer")
            or LocalPlayer:GetAttribute("HeldByPlayer") then
            return
        end

        local character, myRoot = livingRoot(LocalPlayer)
        if not character then return end

        local target = findTarget(myRoot.Position)
        if not target then return end

        rescueBusy = true
        local home = myRoot.CFrame            -- จุดเดิมที่ยืนอยู่ ใช้วางและรอชุบตรงนี้
        local tp = target.player
        local carried = false

        local ok, err = pcall(function()
            local function alive()
                return Toggles.AutoRescueCarry.Value and token == rescueToken and character.Parent and myRoot.Parent
            end

            -- 1) วาปไปหาคนล้ม ยืนติดกัน
            moveTo(character, myRoot, CFrame.new(target.root.Position + Vector3.new(0, 0, STAND_OFFSET)))

            -- 2) รีบกดอุ้มรัวๆ จนเกมยืนยัน (ไม่เกิน 1.5 วิ)
            local deadline = os.clock() + 1.5
            while alive() and os.clock() < deadline do
                if not tp:GetAttribute("Downed") or tp:GetAttribute("HeldByPlayer") and not LocalPlayer:GetAttribute("HoldingPlayer") then
                    break
                end
                pcall(function() Network:FireServer("PickUpPlayer") end)
                task.wait(0.1)
                if LocalPlayer:GetAttribute("HoldingPlayer") or tp:GetAttribute("HeldByPlayer") then
                    carried = true
                    break
                end
            end

            if not carried then
                cooldown[tp.UserId] = os.clock() + 8
                note("อุ้มไม่ได้ ข้ามไปคนถัดไป")
                return
            end

            -- 3) อุ้มเสร็จ -> พากลับจุดเดิม "ทีละช่วง" ให้คนที่ถูกอุ้มตามมาทัน
            --    (วาปทีเดียวไกลๆ แล้วรีบวาง คนล้มยังตามมาไม่ถึงตามเซิร์ฟเวอร์ จึงถูกวางที่เดิม)
            local goal = home.Position
            local carryDeadline = os.clock() + 8
            while alive() and os.clock() < carryDeadline do
                local pos = myRoot.Position
                local delta = goal - pos
                local dist = delta.Magnitude
                if dist > 2 then
                    local step = math.min(dist, 25)
                    moveTo(character, myRoot, CFrame.new(pos + delta.Unit * step) * home.Rotation)
                end
                task.wait(0.08)
                -- รอให้คนที่ถูกอุ้มตามมาอยู่ใกล้ตัวเราก่อนไปต่อ (ไม่เกิน 1 วิต่อช่วง)
                local waitUntil = os.clock() + 1
                while alive() and os.clock() < waitUntil do
                    local _, tr = livingRoot(tp)
                    if not tr or (tr.Position - myRoot.Position).Magnitude <= 10 then break end
                    task.wait(0.05)
                end
                if dist <= 2 then break end
            end
            moveTo(character, myRoot, home)

            -- รอจนคนที่ถูกอุ้มมาอยู่ที่จุดเดิมจริง (ไม่เกิน 2 วิ) แล้วค่อยวาง
            local arriveDeadline = os.clock() + 2
            while alive() and os.clock() < arriveDeadline do
                local _, tr = livingRoot(tp)
                if tr and (tr.Position - myRoot.Position).Magnitude <= 8 then break end
                task.wait(0.05)
            end

            -- 4) วางผู้เล่นลงที่จุดเดิม (ส่งซ้ำจนกว่าเกมบอกว่าวางแล้ว)
            local dropDeadline = os.clock() + 2
            while alive() and os.clock() < dropDeadline do
                pcall(function() Network:FireServer("StopHolding") end)
                task.wait(0.2)
                if not LocalPlayer:GetAttribute("HoldingPlayer") and not tp:GetAttribute("HeldByPlayer") then
                    break
                end
            end
            -- วางแล้วแต่คนล้มยังอยู่ไกลจากจุดเดิม = ตามมาไม่ได้ (ไม่ชุบรอเก้อ)
            task.wait(0.3)
            do
                local _, tr = livingRoot(tp)
                if not tr or (tr.Position - myRoot.Position).Magnitude > 15 then
                    note("วางแล้วแต่ผู้เล่นไม่ได้ย้ายตามมา (เกมไม่ยอมให้พาไกล)")
                    cooldown[tp.UserId] = os.clock() + 10
                    return
                end
            end

            -- 5) ชุบ: ยืนอยู่ใกล้ๆ (เกมชุบเองเมื่ออยู่ในระยะ 10 studs) จนลุกขึ้น หมดเวลา หรือนักฆ่ามา
            local reviveDeadline = os.clock() + REVIVE_TIMEOUT
            while alive() and os.clock() < reviveDeadline do
                if not tp.Parent or not tp:GetAttribute("Downed") then break end
                if killerNear(myRoot.Position, KILLER_CLEAR_DISTANCE) then
                    note("นักฆ่าเข้าใกล้ หยุดชุบ")
                    break
                end
                local _, tr = livingRoot(tp)
                if tr and (tr.Position - myRoot.Position).Magnitude > 8 then
                    moveTo(character, myRoot, CFrame.new(tr.Position + Vector3.new(0, 0, STAND_OFFSET)))
                end
                task.wait(0.2)
            end
            if tp.Parent and not tp:GetAttribute("Downed") then
                note("ชุบ " .. tp.DisplayName .. " สำเร็จ")
            end
            cooldown[tp.UserId] = os.clock() + 3
        end)

        if not ok then
            warn("[DRAGON HUB] AutoRescueCarry:", err)
            cooldown[tp.UserId] = os.clock() + 8
        end
        -- ถ้ายังอุ้มอยู่ตอนออกจากฟังก์ชัน (ถูกปิดกลางทาง/มีข้อผิดพลาด) ให้วางก่อน
        if LocalPlayer:GetAttribute("HoldingPlayer") then
            pcall(function() Network:FireServer("StopHolding") end)
        end
        rescueBusy = false
    end

    Toggles.AutoRescueCarry:OnChanged(function()
        rescueToken += 1
        local token = rescueToken
        if not Toggles.AutoRescueCarry.Value then return end
        if not Network then
            note("โหลดระบบเครือข่ายของเกมไม่ได้ ใช้ฟังก์ชันนี้ไม่ได้")
        end
        task.spawn(function()
            while Toggles.AutoRescueCarry.Value and token == rescueToken do
                local okRun, e = pcall(attemptRescue, token)
                if not okRun then
                    rescueBusy = false
                    warn("[DRAGON HUB] AutoRescueCarry:", e)
                end
                task.wait(0.1)
            end
        end)
    end)

    Library:OnUnload(function()
        rescueToken += 1
        rescueBusy = false
    end)
end

--------------------------------------------------
-- แท็บ หน้าหลัก : ฟาร์ม
--------------------------------------------------
local FarmBox = Tabs.Legit:AddLeftGroupbox("ฟาร์ม")
bigTitle(FarmBox, "ฟาร์ม")

FarmBox:AddToggle("FlyLoot", {
    Text = "บินเก็บของอัตโนมัติ",
    Default = false,
    Tooltip = "บินไปเก็บไอเทมที่อยู่ใกล้ที่สุดเรื่อย ๆ จนหมดแมพ (ใช้ตอนเป็นผู้รอดชีวิต)",
})

-- เลือกความเร็วจากรายการ (ไม่ใช้แถบเลื่อน) ตัวเลข = studs ต่อวินาที
FarmBox:AddDropdown("FlyLootSpeed", {
    Text = "ความเร็วบิน",
    Values = { "ช้า — 30", "ปกติ — 60", "เร็ว — 100", "เร็วมาก — 150", "สุดๆ — 250" },
    Default = 3,
    Multi = false,
    Tooltip = "ถ้าบินเร็วแล้วโดนดึงกลับ/เก็บไม่ติด ให้ลดความเร็วลง",
})

--------------------------------------------------
-- แท็บ หน้าหลัก : ผู้เล่น (วิ่งเร็ว)
--------------------------------------------------
local PlayerBox = Tabs.Legit:AddLeftGroupbox("ผู้เล่น")

PlayerBox:AddToggle("SpeedHack", {
    Text = "วิ่งเร็ว",
    Default = false,
    Tooltip = "เพิ่มความเร็ววิ่งของตัวเอง ปิดแล้วกลับเป็นความเร็วปกติ",
})

-- ช่องพิมพ์ตัวเลขเอง (ไม่ใช้แถบเลื่อน) ช่วง 1-1000
PlayerBox:AddInput("SpeedValue", {
    Default = "50",
    Numeric = true,
    Finished = false,
    Text = "ความเร็ว (พิมพ์ 1-1000)",
    Placeholder = "พิมพ์ตัวเลข 1-1000",
    Tooltip = "พิมพ์ตัวเลข 1 ถึง 1000 (เกิน 1000 จะถูกจำกัดที่ 1000) ความเร็วปกติของเกมอยู่ราว 16-20",
})

PlayerBox:AddToggle("DoubleJump", {
    Text = "กระโดด×2",
    Default = false,
    Tooltip = "กดกระโดดซ้ำกลางอากาศเพื่อกระโดดอีกครั้ง (ครั้งละ 1 ครั้งต่อการลอย แตะพื้นแล้วใช้ได้ใหม่)",
})

--------------------------------------------------
-- แท็บ หน้าหลัก : เดินทะลุ
--------------------------------------------------
local WalkBox = Tabs.Legit:AddLeftGroupbox("เดินทะลุ")
bigTitle(WalkBox, "เดินทะลุ")

WalkBox:AddToggle("WalkThrough", {
    Text = "เดินทะลุ",
    Default = false,
    Tooltip = "เดินทะลุกำแพงและสิ่งของได้ ปิดแล้วกลับมาชนตามปกติ (ยังยืนบนพื้นได้ ไม่ตกแมพ)",
})
pcall(function()
    for _, d in ipairs(WalkBox.BoxOuter:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text == "เดินทะลุ" and d.TextSize ~= TITLE_SIZE then
            d.TextSize = 20   -- ชื่อปุ่มก็ใหญ่
        end
    end
end)
WalkBox:AddBlank(6)

--------------------------------------------------
-- แท็บ หน้าหลัก : บิน
--------------------------------------------------
local FlyBox = Tabs.Legit:AddLeftGroupbox("บิน")
bigTitle(FlyBox, "บิน")

FlyBox:AddToggle("FlyMode", {
    Text = "บิน",
    Default = false,
    Tooltip = "บินไปตามทิศที่กล้องหันและจอยเดิน (ดันจอยไปข้างหน้าแล้วเงยกล้องขึ้น = บินขึ้น) กดปุ่มกระโดดค้างเพื่อพุ่งขึ้น",
})

-- ช่องพิมพ์ตัวเลขเอง (ไม่ใช้แถบเลื่อน) ช่วง 1-1000
FlyBox:AddInput("FlySpeedValue", {
    Default = "60",
    Numeric = true,
    Finished = false,
    Text = "ความเร็วบิน (พิมพ์ 1-1000)",
    Placeholder = "พิมพ์ตัวเลข 1-1000",
    Tooltip = "หน่วยเป็น studs ต่อวินาที เกิน 1000 จะถูกจำกัดที่ 1000 ถ้าบินเร็วแล้วโดนดึงกลับให้ลดลง",
})
FlyBox:AddBlank(6)

-- คอลัมน์ขวาของหน้าหลัก : หัวข้อ ESP (ตัวหนังสือสีขาว)
local MainESP = Tabs.Legit:AddRightGroupbox("ESP")
bigTitle(MainESP, "ESP")
pcall(function()
    for _, d in ipairs(MainESP.BoxOuter:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text == "ESP" then
            d.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end
end)

MainESP:AddToggle("RoleESP", {
    Text = "มอง",
    Default = false,
    Tooltip = "มองบทบาทผู้เล่นทะลุกำแพง: นักฆ่า=แดง ผู้รอดชีวิต=น้ำเงิน คนล้ม=เหลือง",
})

MainESP:AddToggle("NameRoleESP", {
    Text = "มองชื่อผู้เล่น",
    Default = false,
    Tooltip = "แสดงชื่อเหนือหัวทะลุกำแพง: ผู้รอดชีวิต=น้ำเงิน นักฆ่า=แดง",
})

MainESP:AddToggle("ExitESP", {
    Text = "มองทางออก",
    Default = false,
    Tooltip = "ไฮไลท์ประตูทางออกเป็นสีขาว มองทะลุกำแพง",
})

--------------------------------------------------
-- หน้าหลัก คอลัมน์ขวา : ลบหมอก (ถาวร) + แสงสว่าง (ปรับได้ 1-100)
--  - ตั้งซ้ำทุกเฟรม กันเกมรีเซ็ตแสง/หมอกกลับตอนเริ่มรอบหรือเปลี่ยนแมพ (ถาวรจนกว่าจะเอาติ๊กออก)
--  - ลบหมอก: ดัน FogEnd/FogStart ไกลสุด + ทำ Atmosphere ทุกอัน (รวมที่เกมเพิ่มทีหลัง) ให้ความหนาแน่น/หมอกควันเป็น 0
--  - แสงสว่าง: เพิ่ม Brightness + Ambient/OutdoorAmbient ตามระดับที่พิมพ์ ปิดแล้วคืนค่าเดิม
--  - เห็นเฉพาะในเครื่องเรา
--------------------------------------------------
local LightBoxes = {}
;(function()
    local function newBox(name)
        local box = Tabs.Legit:AddRightGroupbox(name)
        bigTitle(box, name)
        table.insert(LightBoxes, box)
        return box
    end

    local FogBox = newBox("ลบหมอก")
    FogBox:AddToggle("NoFogOn", {
        Text = "ลบหมอก",
        Default = true,
        Tooltip = "ลบหมอกออกให้หมดแบบถาวร (เปิดไว้ตั้งแต่เริ่ม เกมจะเปลี่ยนค่ากลับก็ถูกตั้งทับทุกเฟรม) เอาติ๊กออกถ้าอยากได้หมอกเดิมคืน",
    })

    local LightBox = newBox("แสงสว่าง")
    LightBox:AddToggle("LightOn", {
        Text = "แสงสว่าง",
        Default = false,
        Tooltip = "เพิ่มความสว่างของแมพ ปรับระดับได้ที่ช่องด้านล่าง ปิดแล้วคืนค่าเดิม",
    })
    LightBox:AddInput("LightLevel", {
        Default = "50",
        Numeric = true,
        Finished = false,
        Text = "ระดับแสง (พิมพ์ 1-100)",
        Placeholder = "พิมพ์ตัวเลข 1-100",
        Tooltip = "1 = สว่างนิดหน่อย 100 = สว่างสุด (เกิน 100 จะถูกจำกัดที่ 100) ปรับระหว่างเปิดอยู่ได้ทันที",
    })

    local WHITE = Color3.new(1, 1, 1)
    local orig            -- ค่าแสงเดิม (เก็บตอนแตะครั้งแรก)
    local origAtmo = setmetatable({}, { __mode = "k" })

    local function capture()
        if orig then return end
        orig = {
            FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart,
            Brightness = Lighting.Brightness, Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient,
            ExposureCompensation = Lighting.ExposureCompensation,
        }
    end

    local function level()
        local n = tonumber(Options.LightLevel.Value) or 50
        return math.clamp(math.floor(n), 1, 100)
    end

    local function restoreFog()
        if orig then
            pcall(function() Lighting.FogEnd = orig.FogEnd; Lighting.FogStart = orig.FogStart end)
        end
        for a, o in pairs(origAtmo) do
            if a.Parent then
                pcall(function() a.Density = o.Density; a.Haze = o.Haze; a.Glare = o.Glare end)
            end
            origAtmo[a] = nil
        end
    end
    local function restoreLight()
        if orig then
            pcall(function()
                Lighting.Brightness = orig.Brightness
                Lighting.Ambient = orig.Ambient
                Lighting.OutdoorAmbient = orig.OutdoorAmbient
                Lighting.ExposureCompensation = orig.ExposureCompensation
            end)
        end
    end

    Toggles.NoFogOn:OnChanged(function() if not Toggles.NoFogOn.Value then restoreFog() end end)
    Toggles.LightOn:OnChanged(function() if not Toggles.LightOn.Value then restoreLight() end end)

    local conn = RunService.RenderStepped:Connect(function()
        local fog = Toggles.NoFogOn.Value
        local lit = Toggles.LightOn.Value
        if not (fog or lit) then return end
        capture()

        if fog then
            if Lighting.FogEnd < 9e8 then Lighting.FogEnd = 9e9 end
            if Lighting.FogStart < 9e8 then Lighting.FogStart = 9e8 end
            for _, a in ipairs(Lighting:GetChildren()) do
                if a:IsA("Atmosphere") then
                    if not origAtmo[a] then
                        origAtmo[a] = { Density = a.Density, Haze = a.Haze, Glare = a.Glare }
                    end
                    if a.Density ~= 0 then a.Density = 0 end
                    if a.Haze ~= 0 then a.Haze = 0 end
                    if a.Glare ~= 0 then a.Glare = 0 end
                end
            end
        end

        if lit then
            local t = level() / 100
            local b = 2 + t * 4
            local amb = orig.Ambient:Lerp(WHITE, t)
            local out = orig.OutdoorAmbient:Lerp(WHITE, t)
            if Lighting.Brightness ~= b then Lighting.Brightness = b end
            if Lighting.Ambient ~= amb then Lighting.Ambient = amb end
            if Lighting.OutdoorAmbient ~= out then Lighting.OutdoorAmbient = out end
        end
    end)

    Library:OnUnload(function()
        conn:Disconnect()
        restoreFog()
        restoreLight()
    end)
end)()

--------------------------------------------------
-- วาปออกประตู : วาปไปที่พาร์ท Trigger ของประตูทางออกเมื่อประตูเปิด (attribute "Open")
--  - เลือกประตูที่ไกลนักฆ่าที่สุด (ไม่มีนักฆ่า = ใกล้ตัวเรา) ใช้ได้เฉพาะตอนเป็นผู้รอดชีวิต
--  - เขียนไว้ก่อนสวิตช์ (ไม่ผ่านตัวแปร _G) กันขึ้น error "attempt to call a nil value"
--------------------------------------------------
local EscapeSet
do
    local CollectionService = game:GetService("CollectionService")
    local escapeOn, escapeToken = false, 0

    local function note(msg)
        pcall(function() Library:Notify(msg, 4) end)
    end
    local function myRoot()
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r and h and h.Health > 0 then return r end
    end
    local function isKiller(p)
        return (p:GetAttribute("TeamID") or (p.Team and p.Team.Name)) == "Killer"
    end
    local function killerPositions()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and isKiller(p) then
                local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if r then table.insert(list, r.Position) end
            end
        end
        return list
    end
    local function bestOpenTrigger(me)
        local killers = killerPositions()
        local best, bestScore
        for _, m in ipairs(CollectionService:GetTagged("Exit")) do
            if m:GetAttribute("Open") then
                local t = m:FindFirstChild("Trigger", true)
                if t and t:IsA("BasePart") then
                    local score
                    if #killers > 0 then
                        score = math.huge
                        for _, kp in ipairs(killers) do score = math.min(score, (kp - t.Position).Magnitude) end
                    else
                        score = -(me.Position - t.Position).Magnitude
                    end
                    if not bestScore or score > bestScore then best, bestScore = t, score end
                end
            end
        end
        return best
    end
    local function escapeNow(trigger)
        for _ = 1, 20 do
            local r = myRoot()
            if not r or LocalPlayer:GetAttribute("Escaped") then return end
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            local cf = CFrame.new(trigger.Position) * (r.CFrame - r.CFrame.Position)
            pcall(function() r.Parent:PivotTo(cf) end)
            r.CFrame = cf
            if firetouchinterest then
                pcall(function() firetouchinterest(r, trigger, 0) end)
                pcall(function() firetouchinterest(r, trigger, 1) end)
            end
            RunService.Heartbeat:Wait()
        end
    end

    EscapeSet = function(state)
        escapeOn = state and true or false
        escapeToken += 1
        local token = escapeToken
        if not escapeOn then return end
        task.spawn(function()
            local waitedNote = false
            while escapeOn and token == escapeToken do
                local r = myRoot()
                if r and not isKiller(LocalPlayer) and not LocalPlayer:GetAttribute("Escaped") then
                    local t = bestOpenTrigger(r)
                    if t then
                        note("ประตูเปิดแล้ว วาปออก")
                        escapeNow(t)
                        waitedNote = false
                        task.wait(1)
                    elseif not waitedNote then
                        waitedNote = true
                        note("รอประตูทางออกเปิด...")
                    end
                end
                task.wait(0.3)
            end
        end)
    end

    Library:OnUnload(function()
        escapeOn = false
        escapeToken += 1
    end)
end

--------------------------------------------------
-- แท็บ เทเลพอร์ต
--------------------------------------------------
local TPBox = Tabs.Teleport:AddLeftGroupbox("เทเลพอร์ต")
bigTitle(TPBox, "เทเลพอร์ต")

TPBox:AddToggle("EscapeOn", {
    Text = "วาปออกประตูเมื่อประตูเปิด",
    Default = false,
    Tooltip = "ติ๊กค้างไว้ พอประตูทางออกเปิดจะวาปออกจากแมพทันที (ถ้าประตูเปิดอยู่แล้วตอนติ๊กก็ออกเลย) ใช้ตอนเป็นผู้รอดชีวิต",
})
Toggles.EscapeOn:OnChanged(function()
    local ok, e = pcall(EscapeSet, Toggles.EscapeOn.Value)
    if not ok then pcall(function() Library:Notify("ผิดพลาด: " .. tostring(e), 5) end) end
end)
TPBox:AddBlank(6)

--------------------------------------------------
-- แท็บ การแต่งตัว
--------------------------------------------------
local OutfitBoxes = {}
;(function()
    --==================================================
    -- แท็บ การแต่งตัว : ย้ายโค้ดจากสคริปต์ชุดแต่งตัวมาทั้งหมด (ปรับปุ่ม/ช่องกรอกให้เป็นของ Linoria)
    -- ห่อในฟังก์ชันเพื่อไม่ให้กินโควตาตัวแปรของไฟล์หลัก
    --==================================================
        local InsertService      = game:GetService("InsertService")
        local AssetService       = game:GetService("AssetService")
        local MarketplaceService = game:GetService("MarketplaceService")
        local ContentProvider    = game:GetService("ContentProvider")
        local idText = ""
        local busy = false

        local BODY_PROPS = {
            [17] = "Head", [79] = "Head", [27] = "Torso", [28] = "RightArm",
            [29] = "LeftArm", [30] = "LeftLeg", [31] = "RightLeg",
            [11] = "Shirt", [12] = "Pants", [2] = "GraphicTShirt", [18] = "Face",
        }
        local CLASSIC = { [11] = "Shirt", [12] = "Pants", [2] = "ShirtGraphic" }

        -- ปิดการแจ้งเตือนของแท็บชุดแต่งตัวทั้งหมด (ฟังก์ชันว่าง)
        local function outfitNotify(text)
        end

        -- แจ้งเหตุผลเวลาใส่ไม่ได้ (เปิด/ปิดได้ที่สวิตช์ "แสดงเหตุผลที่ใส่ไม่ได้")
        local debugOn = false
        local function dbg(text)
            if not debugOn then return end
            pcall(function() Library:Notify(tostring(text), 6) end)
        end

        -- เรียกฟังก์ชันพร้อมเวลาสูงสุด กันค้างตอนโหลดไอเท็ม (ไม่งั้น busy ค้างแล้วใส่อะไรไม่ได้อีก)
        local function callTimeout(sec, fn)
            local done, ok, res = false, false, nil
            task.spawn(function()
                ok, res = pcall(fn)
                done = true
            end)
            local t = 0
            while not done and t < sec do
                task.wait(0.1)
                t += 0.1
            end
            if not done then return false, "timeout" end
            return ok, res
        end

        local function getHumanoid()
            local char = Players.LocalPlayer.Character
            return char and char:FindFirstChildOfClass("Humanoid")
        end

        -- โหลดโมเดลจากไอดี: GetObjects ก่อน (ฝั่งไคลเอนต์ใช้ได้ดีกว่า) ถ้าไม่ได้ลอง LoadAsset
        local function loadModel(id)
            local ok, objs = callTimeout(10, function()
                return game:GetObjects("rbxassetid://" .. id)
            end)
            if ok and type(objs) == "table" and objs[1] then
                local holder = Instance.new("Model")
                for _, o in ipairs(objs) do o.Parent = holder end
                return holder
            end
            local ok2, model = callTimeout(10, function() return InsertService:LoadAsset(id) end)
            if ok2 and typeof(model) == "Instance" then return model end
            return nil
        end

        -- หาหน้า (Decal) ที่แปะอยู่บนหัวตอนนี้
        local function findFaceDecal()
            local char = Players.LocalPlayer.Character
            local head = char and char:FindFirstChild("Head")
            if not head then return nil end
            for _, d in ipairs(head:GetChildren()) do
                if d:IsA("Decal") and d.Name:lower() == "face" then return d end
            end
            return nil
        end

        -- เช็กว่ารูปของ Decal โหลดขึ้นจริงไหม (false = โหลดไม่ได้แน่ๆ, true = โหลดได้หรือเช็กไม่ได้)
        local function decalLoads(decal)
            local status
            callTimeout(8, function()
                ContentProvider:PreloadAsync({ decal }, function(_, st) status = st end)
            end)
            if status == nil then return true end
            local okE, isOk = pcall(function() return status == Enum.AssetFetchStatus.Success end)
            if not okE then return true end
            return isOk
        end

        -- ไอเท็มขายเงินที่ยังไม่ได้ซื้อ Roblox มักไม่ให้โหลดไปใช้ ใช้บอกเหตุผลให้ชัด
        local function paidHint(info)
            if type(info) == "table" and (tonumber(info.PriceInRobux) or 0) > 0 and not info.IsPublicDomain then
                return " [ไอเท็มนี้ขาย " .. tostring(info.PriceInRobux)
                    .. " Robux ถ้ายังไม่ได้ซื้อ Roblox อาจไม่ให้โหลดไปใช้]"
            end
            return ""
        end

        -- วางหน้าใหม่บนหัว: สร้างแบบโปร่งใสก่อน เช็กว่ารูปโหลดได้ แล้วค่อยลบหน้าเก่า
        -- (โหลดไม่ได้ = ไม่แตะหน้าเดิม ไม่ปล่อยให้หน้าว่างเปล่า) คืน Decal ที่ใส่ หรือ nil + เหตุผล
        local function placeFace(newDecal)
            local char = Players.LocalPlayer.Character
            local head = char and char:FindFirstChild("Head")
            if not head then
                newDecal:Destroy()
                return nil, "ไม่พบหัวตัวละคร"
            end
            newDecal.Name = "face"
            newDecal.Face = Enum.NormalId.Front
            newDecal.Transparency = 1
            newDecal.Parent = head
            if not decalLoads(newDecal) then
                newDecal:Destroy()
                return nil, "โหลดรูปหน้าไม่ขึ้น"
            end
            for _, d in ipairs(head:GetChildren()) do
                if d ~= newDecal and d:IsA("Decal") and d.Name:lower() == "face" then d:Destroy() end
            end
            newDecal.Transparency = 0
            -- หัว Dynamic Head จะซ่อนหน้าธรรมดา ต้องทำให้หัวแสดง Decal ได้
            pcall(function() head.Transparency = 0 end)
            return newDecal
        end

        -- สำรองสุดท้ายของหน้า: ตั้ง Texture ของ Decal ตรง ๆ ด้วยไอดี (ไม่ต้องโหลดโมเดล)
        local function applyFaceByTexture(id)
            local d = Instance.new("Decal")
            d.Texture = "rbxassetid://" .. id
            return placeFace(d)
        end

        -- ใส่หน้าด้วยมือ: เอา Decal จากโมเดลไปแปะที่หัวตรง ๆ (ใช้ได้แม้ ApplyDescription ไม่ยอมเปลี่ยนหน้า)
        local function applyFaceFromModel(model)
            local src = model and model:FindFirstChildWhichIsA("Decal", true)
            if not src then return nil, "โมเดลหน้าไม่มี Decal" end
            return placeFace(src:Clone())
        end

        -- หา "ชิ้นหัว" ในโมเดลที่โหลดมา โดยไม่พึ่งชื่อหรือ MeshId (หัว Dynamic Head โครงสร้างต่างจากหัวธรรมดา)
        local function findHeadSource(model)
            if not model then return nil end
            local best, bestScore
            for _, d in ipairs(model:GetDescendants()) do
                if d:IsA("BasePart") and d.Name ~= "Handle" then
                    local score = 1
                    if d:IsA("MeshPart") then score += 2 end
                    if d.Name == "Head" then score += 10 end
                    if d:FindFirstChildWhichIsA("FaceControls") then score += 20 end
                    if d:FindFirstChildWhichIsA("WrapTarget") then score += 5 end
                    if not bestScore or score > bestScore then best, bestScore = d, score end
                end
            end
            return best
        end

        -- สรุปว่าในโมเดลที่โหลดมามีอะไรบ้าง (ไว้แจ้งเวลาใส่หัวไม่ได้ จะได้รู้สาเหตุ)
        local function describeModel(model)
            if not model then return "ไม่มีโมเดล" end
            local out = {}
            for _, d in ipairs(model:GetDescendants()) do
                out[#out + 1] = d.ClassName .. ":" .. d.Name
                if #out >= 8 then break end
            end
            if #out == 0 then return "โมเดลว่างเปล่า" end
            return table.concat(out, ", ")
        end

        -- ใส่หัวด้วยมือ: สลับ "ชิ้นหัว" ทั้งชิ้น (MeshId เขียนทับตรง ๆ ไม่ได้ฝั่งไคลเอนต์)
        -- คืนชิ้นหัวใหม่ หรือ nil + เหตุผล
        local function swapHeadPart(char, src)
            local old = char:FindFirstChild("Head")
            if not (old and src and src:IsA("BasePart")) then
                return nil, "ไม่พบหัวเดิมหรือชิ้นหัวใหม่"
            end
            local newHead = src:Clone()
            if not newHead then return nil, "คัดลอกชิ้นหัวไม่ได้" end
            newHead.Name = "Head"
            newHead.Anchored = false
            newHead.Transparency = 0
            pcall(function() newHead.CanCollide = old.CanCollide end)
            newHead.CFrame = old.CFrame

            -- ย้ายข้อต่อ (คอ) จากหัวเดิม / ย้าย Attachment เดิมมาเฉพาะอันที่หัวใหม่ไม่มี
            local motors = {}
            for _, c in ipairs(old:GetChildren()) do
                if c:IsA("Motor6D") then
                    local dup = newHead:FindFirstChild(c.Name)
                    if dup and dup:IsA("Motor6D") then dup:Destroy() end
                    c.Parent = newHead
                    motors[#motors + 1] = c
                elseif c:IsA("Attachment") and not newHead:FindFirstChild(c.Name) then
                    c.Parent = newHead
                end
            end

            newHead.Parent = char

            -- ผมหมวกที่ติดหัวเดิม: ย้ายมาติดจุดเดียวกันบนหัวใหม่ ให้ตำแหน่งพอดีกับหัวใหม่
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("Weld") and d.Part0 == old and d.Part1 and d.Part1.Name == "Handle" then
                    pcall(function()
                        local att1 = d.Part1:FindFirstChildOfClass("Attachment")
                        local att0 = att1 and newHead:FindFirstChild(att1.Name)
                        if att0 and att0:IsA("Attachment") then
                            d.C0 = att0.CFrame
                            d.C1 = att1.CFrame
                        end
                    end)
                end
            end
            -- ข้อต่อ/ตัวเชื่อมทั้งหมดที่เคยติดหัวเดิม ให้มาติดหัวใหม่ (ต้องทำหลังใส่เข้าตัวละคร ไม่งั้นข้อต่อคอหลุด)
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("Motor6D") or d:IsA("Weld") or d:IsA("WeldConstraint") then
                    if d.Part0 == old then d.Part0 = newHead end
                    if d.Part1 == old then d.Part1 = newHead end
                end
            end
            -- คอ: จัดให้ตรงกับจุดต่อคอของหัวใหม่
            local neckAtt = newHead:FindFirstChild("NeckRigAttachment")
            if neckAtt and neckAtt:IsA("Attachment") then
                for _, m in ipairs(motors) do
                    if m.Name == "Neck" then pcall(function() m.C1 = neckAtt.CFrame end) end
                end
            end
            -- หัว R6 แบบ SpecialMesh ที่ไม่มี Decal: เอา Decal หน้าเดิมมาใส่ (หัวไดนามิกไม่ต้อง)
            if not src:IsA("MeshPart") and not newHead:FindFirstChildWhichIsA("Decal") then
                for _, c in ipairs(old:GetChildren()) do
                    if c:IsA("Decal") then c.Parent = newHead end
                end
            end
            old:Destroy()
            return newHead
        end

        -- ใส่หัวจากชิ้นหัวที่มีอยู่แล้ว คืนหัวใหม่ หรือ nil + เหตุผล
        local function applyHeadPart(src)
            local char = Players.LocalPlayer.Character
            if not (char and src) then return nil, "ไม่พบตัวละครหรือชิ้นหัว" end
            local newHead, why

            local head = char:FindFirstChild("Head")
            if head and src:IsA("MeshPart") and head:IsA("MeshPart") then
                -- ลองเปลี่ยนเมชตรง ๆ ก่อน (บางตัวรันเนอร์ทำได้) แล้วเช็กว่าเปลี่ยนจริง
                pcall(function() head.MeshId = src.MeshId end)
                if src.MeshId ~= "" and head.MeshId == src.MeshId then
                    newHead = head
                    pcall(function() head.TextureID = src.TextureID end)
                    pcall(function() head.Size = src.Size end)
                end
            end
            if not newHead then
                newHead, why = swapHeadPart(char, src)
            end
            if not newHead then return nil, why end

            for _, c in ipairs(src:GetChildren()) do
                if c:IsA("SurfaceAppearance") or c:IsA("FaceControls") or c:IsA("WrapTarget")
                    or c:IsA("WrapLayer") or c:IsA("Decal") then
                    if c.Parent ~= newHead and not newHead:FindFirstChild(c.Name) then
                        for _, o in ipairs(newHead:GetChildren()) do
                            if o.ClassName == c.ClassName then o:Destroy() end
                        end
                        pcall(function() c:Clone().Parent = newHead end)
                    end
                end
            end
            pcall(function() newHead.Transparency = 0 end)
            return newHead
        end

        local function applyHeadFromModel(model)
            local src = findHeadSource(model)
            if not src then return nil, "ไม่พบชิ้นหัวในโมเดลที่โหลดมา" end
            return applyHeadPart(src)
        end

        -- ให้เอนจิน Roblox ประกอบหัวจากไอดีให้เอง (ไม่ต้องพึ่งโครงสร้างโมเดลที่โหลดมา) คืนชิ้นหัว + ตัวจำลอง
        local function headFromEngine(id)
            local hum = getHumanoid()
            local rigType = (hum and hum.RigType) or Enum.HumanoidRigType.R15
            local ok, rig = callTimeout(20, function()
                local d = Instance.new("HumanoidDescription")
                d.Head = id
                return Players:CreateHumanoidModelFromDescription(d, rigType)
            end)
            if ok and typeof(rig) == "Instance" then
                local h = rig:FindFirstChild("Head")
                if h and h:IsA("BasePart") then return h, rig end
                pcall(function() rig:Destroy() end)
                return nil, "สร้างตัวจำลองแล้วไม่มีหัว"
            end
            return nil, tostring(rig)
        end

        -- MoodAnimation (ท่าสีหน้าที่มากับบันเดิลหัว) ใส่ฝั่งเราไม่ได้และไม่จำเป็นต่อรูปหัว จึงข้าม
        local SKIP_MOOD = "ท่าสีหน้า (MoodAnimation) ข้ามไป"

        -- ทางสำรองเมื่อดึงข้อมูลไอเท็มไม่ได้ (404): ลองยัดไอดีเป็น Head / Face ผ่าน ApplyDescription แล้วเช็กผล
        local function blindApply(id)
            local hum = getHumanoid()
            if not hum then return false end
            for _, prop in ipairs({ "Head", "Face" }) do
                local okD, desc = pcall(function() return hum:GetAppliedDescription() end)
                if okD and desc then
                    local before = desc[prop]
                    desc[prop] = id
                    callTimeout(12, function() hum:ApplyDescription(desc) end)
                    local okV, applied = pcall(function() return hum:GetAppliedDescription()[prop] end)
                    if okV and applied == id then return true, prop end
                    -- ไม่ติด: คืนค่าเดิม
                    pcall(function()
                        local d2 = hum:GetAppliedDescription()
                        d2[prop] = before
                        hum:ApplyDescription(d2)
                    end)
                end
            end
            return false
        end

        -- ใส่ไอเท็ม 1 ชิ้น คืนค่า true หรือ false + เหตุผล
        local function wearAsset(id, depth)
            depth = depth or 0
            local hum = getHumanoid()
            if not hum then return false, "ไม่พบตัวละคร" end

            -- ใส่ทุกชิ้นในบันเดิล (หัว/หน้า/แขนขา/แอ็กเซสซอรี่) + ชุดสำเร็จรูป (UserOutfit) ถ้ามี
            local function wearBundleItems(details)
                local anyOk, reasons = false, {}
                -- 1) ชุดสำเร็จรูปของบันเดิล (ถ้ามี)
                for _, item in ipairs(details.Items or {}) do
                    if item.Type == "UserOutfit" then
                        local okO, d = pcall(function()
                            return Players:GetHumanoidDescriptionFromOutfitId(item.Id)
                        end)
                        if okO and d and pcall(function() hum:ApplyDescription(d) end) then
                            anyOk = true
                        end
                    end
                end
                -- 2) ไอเท็มทีละชิ้น (บันเดิลหัว/หน้ามักเป็นชนิดนี้)
                for _, item in ipairs(details.Items or {}) do
                    if item.Type == "Asset" and tonumber(item.Id) then
                        local g, why = wearAsset(tonumber(item.Id), depth + 1)
                        if g then
                            anyOk = true
                        elseif why ~= SKIP_MOOD then
                            table.insert(reasons, tostring(item.Id) .. ": " .. tostring(why))
                        end
                        task.wait(0.2)
                    end
                end
                if anyOk then return true, nil, "body" end
                return false, "ใส่บันเดิลไม่ได้ (" .. table.concat(reasons, " | ") .. ")"
            end

            local okInfo, info = callTimeout(6, function()
                return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
            end)
            local typeId = okInfo and type(info) == "table" and info.AssetTypeId or nil
            if not typeId then
                -- ไอดีนี้ไม่ใช่ไอเท็มเดี่ยว: ลองเป็นบันเดิลก่อน (เร็วกว่าและไม่ลองมั่ว)
                if depth < 2 then
                    local okB0, details0 = callTimeout(8, function()
                        return AssetService:GetBundleDetailsAsync(id)
                    end)
                    if okB0 and type(details0) == "table" and details0.Items then
                        return wearBundleItems(details0)
                    end
                end
                dbg("ดึงประเภทไอเท็ม " .. id .. " ไม่ได้ (" .. tostring(info) .. ") จะลองเดาจากโมเดล")
            end
            if typeId == 78 then return false, SKIP_MOOD end

            -- ส่วนร่างกาย / เสื้อ / กางเกง / หน้า
            local prop = typeId and BODY_PROPS[typeId]
            if prop then
                local d0 = (typeId == 18) and findFaceDecal() or nil
                local faceBefore = d0 and d0.Texture or ""
                local descOk, descVerified, applyErr = false, false, nil
                local okD, desc = pcall(function() return hum:GetAppliedDescription() end)
                if okD and desc then
                    desc[prop] = id
                    descOk, applyErr = callTimeout(12, function() hum:ApplyDescription(desc) end)
                    -- เช็กว่าเกมรับค่าจริงไหม
                    pcall(function()
                        descVerified = hum:GetAppliedDescription()[prop] == id
                    end)
                end
                -- หน้า: ถ้า ApplyDescription เปลี่ยนหน้าให้จริง (รูปหน้าบนหัวเปลี่ยน) ใช้เลย
                -- ถ้าไม่เปลี่ยน แปะ Decal เองทีละวิธี และเช็กว่ารูปโหลดขึ้นจริง ไม่รายงานว่าสำเร็จมั่ว
                if typeId == 18 then
                    local d2 = findFaceDecal()
                    if d2 and d2.Texture ~= "" and d2.Texture ~= faceBefore then
                        return true, d2, "body"
                    end
                    local m = loadModel(id)
                    local deco, why1 = nil, nil
                    if m then deco, why1 = applyFaceFromModel(m) end
                    if m then pcall(function() m:Destroy() end) end
                    if deco then return true, deco, "body" end
                    local deco2, why2 = applyFaceByTexture(id)
                    if deco2 then return true, deco2, "body" end
                    return false, "ใส่หน้าไม่ได้ (เกมรับค่า=" .. tostring(descVerified)
                        .. ", โหลดโมเดล=" .. tostring(m ~= nil)
                        .. ", " .. tostring(why1 or why2 or "ไม่ทราบสาเหตุ") .. ")" .. paidHint(info)
                end
                -- หัว: ApplyDescription ผ่านแต่เกมมักไม่เปลี่ยนให้จริง จึงใส่ทับด้วยมืออีกที
                --   วิธี 1 = หาชิ้นหัวในโมเดลที่โหลดมา, วิธี 2 = ให้เอนจินประกอบหัวให้จากไอดี
                if prop == "Head" then
                    local m = loadModel(id)
                    local newHead, why1 = nil, nil
                    if m then newHead, why1 = applyHeadFromModel(m) end
                    local seen = describeModel(m)
                    if m then pcall(function() m:Destroy() end) end
                    local why2
                    if not newHead then
                        local src, rig = headFromEngine(id)
                        if src then
                            newHead, why2 = applyHeadPart(src)
                            pcall(function() rig:Destroy() end)
                        else
                            why2 = rig
                        end
                    end
                    if newHead then return true, newHead, "body" end
                    if descVerified then return true, nil, "body" end
                    return false, "ใส่หัวไม่ได้ (type=" .. tostring(typeId) .. ", apply=" .. tostring(descOk)
                        .. (descOk and "" or (" [" .. tostring(applyErr) .. "]"))
                        .. ", เกมรับค่า=" .. tostring(descVerified) .. ", โหลดโมเดล=" .. tostring(m ~= nil)
                        .. ", ในโมเดล=[" .. seen .. "], เหตุ1=" .. tostring(why1)
                        .. ", เหตุ2=" .. tostring(why2) .. ")"
                end
                if descOk then return true, nil, "body" end
                local cls = CLASSIC[typeId]
                if cls then
                    local m = loadModel(id)
                    local item = m and m:FindFirstChildWhichIsA(cls, true)
                    local char = Players.LocalPlayer.Character
                    if item and char then
                        for _, old in ipairs(char:GetChildren()) do
                            if old:IsA(cls) then old:Destroy() end
                        end
                        item.Parent = char
                        pcall(function() m:Destroy() end)
                        return true, item
                    end
                    if m then pcall(function() m:Destroy() end) end
                end
                return false, "ประเภท " .. tostring(typeId) .. " เกมไม่ให้เปลี่ยน"
            end

            -- แอ็กเซสซอรี่ / เสื้อผ้าเลเยอร์
            local model = loadModel(id)
            if not typeId and not model then
                local okB2, whichProp = blindApply(id)
                if okB2 then return true, nil, "body" end
            end
            local acc = model and model:FindFirstChildWhichIsA("Accessory", true)
            if acc then
                acc.Parent = nil
                local char = Players.LocalPlayer.Character
                local okAdd = pcall(function() hum:AddAccessory(acc) end)
                pcall(function() model:Destroy() end)
                if not okAdd then
                    pcall(function() acc.Parent = char end)
                end
                -- เช็กว่าติดตัวจริงไหม ถ้าไม่ติด (ไม่มี weld) ให้ติดเองด้วยมือ
                task.wait(0.15)
                local handle = acc:FindFirstChild("Handle")
                if not (char and acc:IsDescendantOf(char) and handle) then
                    return false, "ไอเท็มหลุดออกจากตัว (เกมลบทิ้ง)"
                end
                local welded = handle:FindFirstChildWhichIsA("Weld", true)
                    or handle:FindFirstChildWhichIsA("WeldConstraint", true)
                if not welded then
                    local att = handle:FindFirstChildOfClass("Attachment")
                    local target
                    if att then
                        for _, d in ipairs(char:GetDescendants()) do
                            if d:IsA("Attachment") and d.Name == att.Name and d.Parent ~= handle then
                                target = d
                                break
                            end
                        end
                    end
                    if att and target then
                        pcall(function()
                            handle.Anchored = false
                            local w = Instance.new("Weld")
                            w.Name = "AccessoryWeld"
                            w.Part0 = target.Parent
                            w.Part1 = handle
                            w.C0 = target.CFrame
                            w.C1 = att.CFrame
                            w.Parent = handle
                        end)
                    else
                        return false, "ไม่มีจุดติดบนตัว (อาจเป็นเสื้อผ้าเลเยอร์ที่ตัวละครนี้ไม่รองรับ)"
                    end
                end
                pcall(function() handle.Transparency = 0 end)
                return true, acc
            end
            -- ถ้า GetProductInfo พลาดแต่โมเดลเป็น Decal (หน้า) ให้ใส่เป็นหน้า
            if model and model:FindFirstChildWhichIsA("Decal", true) then
                local deco = applyFaceFromModel(model)
                if deco then
                    pcall(function() model:Destroy() end)
                    return true, deco, "body"
                end
            end
            -- ถ้า GetProductInfo พลาดแต่โมเดลมีหัว (MeshPart ชื่อ Head) ให้ใส่เป็นหัว
            if model and model:FindFirstChild("Head", true) and findHeadSource(model) then
                local nh = applyHeadFromModel(model)
                if nh then
                    pcall(function() model:Destroy() end)
                    return true, nh, "body"
                end
            end
            if model then pcall(function() model:Destroy() end) end

            -- ลองเป็นบันเดิล: ใส่ทุกชิ้นข้างใน (หัว/หน้า/แขนขา/แอ็กเซสซอรี่) ไม่ใช่แค่ UserOutfit
            local okB, details = callTimeout(8, function() return AssetService:GetBundleDetailsAsync(id) end)
            if okB and type(details) == "table" and depth < 2 then
                return wearBundleItems(details)
            end
            if not typeId then
                local deco = applyFaceByTexture(id)
                if deco then
                    dbg("ไม่พบข้อมูลไอเท็ม ลองตั้งเป็นรูปหน้าตรง ๆ แล้ว (ถ้าไม่เห็นหน้า แปลว่าไอดีนี้ไม่ใช่ไอดีไอเท็มหน้า/หัว)")
                    return true, deco, "body"
                end
            end
            return false, "ไม่พบไอดีนี้ / โหลดโมเดลไม่ได้ (type=" .. tostring(typeId) .. ", โหลดโมเดล=" .. tostring(model ~= nil) .. ")" .. paidHint(info)
        end

        -- จำชุดที่ใส่สำเร็จไว้ เพื่อใส่ซ้ำเมื่อตาย/เกิดใหม่/ของหลุด
        local wornIds, wornObjs, wornKind = {}, {}, {}
        local keepOn = false

        local function remember(id, obj, kind)
            if not table.find(wornIds, id) then table.insert(wornIds, id) end
            wornObjs[id] = obj
            wornKind[id] = kind
        end

        local function wearAll(textOverride)
            if busy then return end
            local ids = {}
            local source = type(textOverride) == "string" and textOverride or idText
            for num in tostring(source):gmatch("%d+") do
                table.insert(ids, tonumber(num))
            end
            if #ids == 0 then
                outfitNotify("กรุณาใส่ไอดีก่อน")
                return
            end
            busy = true
            local okCount, fails = 0, {}
            local okRun, errRun = pcall(function()
                for _, id in ipairs(ids) do
                    local good, why, kind = wearAsset(id)
                    if good then
                        okCount += 1
                        remember(id, typeof(why) == "Instance" and why or nil, kind)
                    else
                        table.insert(fails, id .. " (" .. tostring(why) .. ")")
                    end
                    task.wait(0.2)
                end
            end)
            busy = false
            if not okRun then
                table.insert(fails, "error: " .. tostring(errRun))
            end
            if #fails == 0 then
                dbg("ใส่แล้ว " .. okCount .. " ชิ้น")
            else
                dbg("ใส่ได้ " .. okCount .. " ชิ้น ไม่ได้: " .. table.concat(fails, ", "))
            end
        end

        -- ใส่ชุดที่จำไว้กลับมา
        --   onlyMissing = false : ใส่ใหม่ทั้งหมด (ใช้ตอนเกิดใหม่)
        --   onlyMissing = true  : ใส่เฉพาะชิ้นที่หลุดออกจากตัว
        local restoring = false
        local function restoreWorn(onlyMissing)
            if restoring or busy or not keepOn or #wornIds == 0 then return nil end
            local char = Players.LocalPlayer.Character
            local hum = getHumanoid()
            if not char or not hum or hum.Health <= 0 then return nil end
            local okN, tryN = 0, 0
            restoring = true
            pcall(function()
            -- ส่วนร่างกาย/บันเดิลต้องมาก่อน ไม่งั้น ApplyDescription จะล้างแอ็กเซสซอรี่ที่เพิ่มไว้
            for pass = 1, 2 do
                for _, id in ipairs(wornIds) do
                    local isBody = wornKind[id] == "body"
                    if (pass == 1) == isBody then
                        local obj = wornObjs[id]
                        local missing = (not obj) or (not obj.Parent) or (not obj:IsDescendantOf(char))
                        if (not onlyMissing and true) or (onlyMissing and obj ~= nil and missing) then
                            tryN += 1
                            local good, ret = wearAsset(id)
                            if good then
                                okN += 1
                                wornObjs[id] = typeof(ret) == "Instance" and ret or nil
                            end
                            task.wait(0.15)
                        end
                    end
                end
            end
            end)
            restoring = false
            return okN, tryN
        end

        -- เกิดใหม่หลังตาย: รอเกมโหลดหน้าตาตัวละครเสร็จ แล้วใส่ชุดกลับให้ + เช็กซ้ำหลายรอบ
        Players.LocalPlayer.CharacterAdded:Connect(function(char)
            if not keepOn or #wornIds == 0 then return end
            task.spawn(function()
                local lp = Players.LocalPlayer
                char:WaitForChild("Humanoid", 10)
                char:WaitForChild("HumanoidRootPart", 10)
                local loaded = false
                local conn = lp.CharacterAppearanceLoaded:Connect(function() loaded = true end)
                local waited = 0
                while not loaded and waited < 3 do
                    task.wait(0.2)
                    waited += 0.2
                end
                conn:Disconnect()
                task.wait(0.3)
                if lp.Character ~= char then return end
                local okN, tryN = restoreWorn(false)
                if okN then
                    outfitNotify("ใส่ชุดกลับแล้ว " .. okN .. "/" .. tryN .. " ชิ้น")
                else
                    outfitNotify("ใส่ชุดกลับไม่ได้ (ระบบกำลังทำงานอยู่ หรือตัวละครยังไม่พร้อม)")
                end
                -- เผื่อเกมใส่ชุดทับ/ลบของทีหลัง ลองเช็กของที่หายอีก 3 รอบ
                for _, delay in ipairs({ 1.5, 2, 3 }) do
                    task.wait(delay)
                    if lp.Character ~= char then return end
                    restoreWorn(true)
                end
            end)
        end)

        -- ตัวเฝ้า: ถ้าของหลุดจากตัวระหว่างเล่น ใส่กลับให้ทุก 2 วินาที
        task.spawn(function()
            while true do
                task.wait(2)
                pcall(restoreWorn, true)
            end
        end)

        local HttpService = game:GetService("HttpService")
        local SAVE_FILE = "DRAGON_outfits.json"
        local savedOutfits = {}     -- [ชื่อ] = "ไอดี ไอดี ไอดี"
        local nameText = ""
        local selectedName = nil

        pcall(function()
            if isfile and isfile(SAVE_FILE) then
                local data = HttpService:JSONDecode(readfile(SAVE_FILE))
                if type(data) == "table" then savedOutfits = data end
            end
        end)

        local function persistOutfits()
            local ok = pcall(function()
                writefile(SAVE_FILE, HttpService:JSONEncode(savedOutfits))
            end)
            return ok
        end

        local function outfitNames()
            local names = {}
            for name in pairs(savedOutfits) do table.insert(names, name) end
            table.sort(names)
            return names
        end

        local EMPTY_LABEL = "(ยังไม่มีชุดที่บันทึก)"
        local function dropdownValues()
            local names = outfitNames()
            if #names == 0 then names = { EMPTY_LABEL } end
            return names
        end

        local RunService = game:GetService("RunService")

        local headHideEnabled = false
        local headHideConn
        local hiddenHead   -- ชิ้นหัวที่ถูกซ่อนอยู่ตอนนี้

        local function restoreHead()
            if hiddenHead and hiddenHead.Parent then
                pcall(function() hiddenHead.LocalTransparencyModifier = 0 end)
            end
            hiddenHead = nil
        end

        local function startHeadHide()
            if headHideConn then return end
            headHideConn = RunService.RenderStepped:Connect(function()
                if not headHideEnabled then return end
                local char = Players.LocalPlayer.Character
                local head = char and char:FindFirstChild("Head")
                if not (head and head:IsA("BasePart")) then return end

                -- หัวถูกเปลี่ยนชิ้น (เกิดใหม่ / ใส่หัวใหม่) -> คืนชิ้นเก่า แล้วซ่อนชิ้นใหม่
                if hiddenHead ~= head then
                    restoreHead()
                    hiddenHead = head
                end
                if head.LocalTransparencyModifier ~= 1 then
                    head.LocalTransparencyModifier = 1
                end
            end)
        end

        local function stopHeadHide()
            if headHideConn then
                headHideConn:Disconnect()
                headHideConn = nil
            end
            restoreHead()
        end

    ----------------------------------------------------
    -- หน้าตา UI ของแท็บ การแต่งตัว
    ----------------------------------------------------
    local function newBox(side, name)
        local box = (side == "right") and Tabs.Outfit:AddRightGroupbox(name) or Tabs.Outfit:AddLeftGroupbox(name)
        bigTitle(box, name)
        table.insert(OutfitBoxes, box)
        return box
    end


    -- ปุ่มกดครั้งเดียว: ใช้ Button จริงแทน Toggle ที่ต้องแตะช่องติ๊ก
    -- ช่วยให้กดจากหน้าจอสัมผัสได้ตรงไปตรงมา และไม่ต้องสั่งปิด Toggle เอง
    local function tickAction(box, idx, text, tip, fn)
        box:AddButton({
            Text = text,
            Tooltip = tip,
            Func = function()
                task.spawn(function()
                    local ok, err = pcall(fn)
                    if not ok then
                        dbg("ทำรายการไม่สำเร็จ: " .. tostring(err))
                    end
                end)
            end,
        })
    end

    -- ซ้าย: ใส่ไอเท็มด้วยไอดี
    local WearBox = newBox("left", "ใส่ไอเท็มด้วยไอดี")
    WearBox:AddInput("OutfitId", {
        Default = "",
        Numeric = false,
        Finished = false,
        Text = "ไอดี",
        Placeholder = "ID",
        Tooltip = "ใส่ไอดีแล้วกด Enter ใส่ทันที (หลายไอดีคั่นด้วยเว้นวรรค)",
    })
    Options.OutfitId:OnChanged(function()
        local text = tostring((Options.OutfitId and Options.OutfitId.Value) or "")
        if text == idText then return end   -- กันใส่ซ้ำเมื่อข้อความไม่เปลี่ยน
        idText = text
        if idText:find("%d") then
            task.spawn(wearAll)
        end
    end)
    tickAction(WearBox, "OutfitWearNow", "ใส่เลย", "ใส่ไอดีที่กรอกไว้อีกครั้ง", function() task.spawn(wearAll) end)

    -- ซ้าย: กันชุดหาย
    local KeepBox = newBox("left", "กันชุดหาย")
    KeepBox:AddToggle("OutfitKeep", {
        Text = "ใส่ชุดซ้ำอัตโนมัติ",
        Default = false,
        Tooltip = "ตายหรือเกิดใหม่แล้วใส่ชุดกลับให้ และใส่ใหม่ถ้าของหลุดจากตัว",
    })
    Toggles.OutfitKeep:OnChanged(function() keepOn = Toggles.OutfitKeep.Value end)
    KeepBox:AddToggle("OutfitDebug", {
        Text = "แสดงเหตุผลที่ใส่ไม่ได้",
        Default = false,
        Tooltip = "ขึ้นข้อความแจ้งผลหลังใส่ (ปิดได้ถ้าไม่ต้องการ)",
    })
    Toggles.OutfitDebug:OnChanged(function() debugOn = Toggles.OutfitDebug.Value end)
    tickAction(KeepBox, "OutfitForget", "ล้างชุดที่จำไว้", "ลืมชุดที่ใส่ไว้ จะไม่ใส่ซ้ำให้อีก (ของที่ติดตัวอยู่ไม่ถูกถอด)", function()
            wornIds, wornObjs, wornKind = {}, {}, {}
            outfitNotify("ล้างชุดที่จำไว้แล้ว")
        end)

    -- ขวา: บันทึกชุด
    local SaveBox = newBox("right", "บันทึกชุด")
    SaveBox:AddInput("OutfitName", {
        Default = "",
        Numeric = false,
        Finished = false,
        Text = "ชื่อชุด",
        Placeholder = "เช่น เจ้าหญิงไดโน",
        Tooltip = "ตั้งชื่อให้ชุดที่จะบันทึก (ชื่อซ้ำจะทับของเดิม) พิมพ์แล้วกด Enter",
    })
    Options.OutfitName:OnChanged(function()
        nameText = (tostring((Options.OutfitName and Options.OutfitName.Value) or ""):gsub("^%s+", ""):gsub("%s+$", ""))
    end)

    local function refreshDropdown(selectName)
        local values = dropdownValues()
        selectedName = selectName or values[1]
        if selectedName == EMPTY_LABEL then selectedName = nil end
        pcall(function() Options.OutfitSaved:SetValues(values) end)
        pcall(function() Options.OutfitSaved:SetValue(selectedName or values[1]) end)
    end

    tickAction(SaveBox, "OutfitSaveBtn", "บันทึกชุด", "เก็บไอดีที่กรอกไว้ในช่อง ไอดี ไว้ใต้ชื่อนี้", function()
            -- อ่านค่าจากช่องโดยตรงตอนกดบันทึก ไม่พึ่ง callback ที่อาจยังไม่อัปเดต
            local rawIds = tostring((Options.OutfitId and Options.OutfitId.Value) or idText or "")
            idText = rawIds
            local ids = {}
            for num in rawIds:gmatch("%d+") do
                table.insert(ids, num)
            end
            if #ids == 0 then
                dbg("ยังไม่พบ ID ตัวเลขในช่องไอดี ตรวจสอบว่าใส่ ID แล้ว")
                return
            end
            local rawName = tostring((Options.OutfitName and Options.OutfitName.Value) or nameText or "")
            local name = rawName:gsub("^%s+", ""):gsub("%s+$", "")
            nameText = name
            if name == "" then
                local n = #outfitNames() + 1
                name = "ชุด " .. n
                while savedOutfits[name] do n += 1; name = "ชุด " .. n end
            end
            local existed = savedOutfits[name] ~= nil
            savedOutfits[name] = table.concat(ids, " ")
            local okSave = persistOutfits()
            refreshDropdown(name)
            dbg((existed and "อัปเดตชุด " or "บันทึกชุด ") .. name
                .. " (" .. #ids .. " ไอดี)"
                .. (okSave and "" or " | เก็บในไฟล์ไม่ได้ จะหายเมื่อปิดสคริปต์"))
        end)

    -- ขวา: ชุดที่บันทึกไว้
    local ListBox = newBox("right", "ชุดที่บันทึกไว้")
    local initial = dropdownValues()
    selectedName = (initial[1] ~= EMPTY_LABEL) and initial[1] or nil
    ListBox:AddDropdown("OutfitSaved", {
        Values = initial,
        Default = 1,
        Multi = false,
        Text = "เลือกชุด",
        Tooltip = "เลือกชุดที่เคยบันทึกไว้",
    })
    Options.OutfitSaved:OnChanged(function()
        local option = Options.OutfitSaved.Value
        if option == EMPTY_LABEL then option = nil end
        selectedName = option
    end)
    tickAction(ListBox, "OutfitWearSaved", "ใส่ชุดที่เลือก", "ใส่ไอดีทั้งหมดของชุดที่เลือกไว้", function()
            local ids = selectedName and savedOutfits[selectedName]
            if not ids then
                dbg("ยังไม่ได้เลือกชุด")
                return
            end
            task.spawn(wearAll, ids)
        end)
    tickAction(ListBox, "OutfitDelSaved", "ลบชุดที่เลือก", "ลบชุดที่เลือกออกจากรายการที่บันทึกไว้", function()
            if not (selectedName and savedOutfits[selectedName]) then
                dbg("ยังไม่ได้เลือกชุด")
                return
            end
            local gone = selectedName
            savedOutfits[gone] = nil
            persistOutfits()
            refreshDropdown(nil)
            dbg("ลบชุด " .. gone .. " แล้ว")
        end)

    -- ขวา: ปรับแต่งร่างกาย
    local BodyBox = newBox("right", "ปรับแต่งร่างกาย")
    BodyBox:AddToggle("HeadHide", {
        Text = "หัวหาย",
        Default = false,
        Tooltip = "ซ่อนเฉพาะหัว ส่วนอื่นอยู่ครบ (เห็นเฉพาะในเครื่องเรา)",
    })
    Toggles.HeadHide:OnChanged(function()
        headHideEnabled = Toggles.HeadHide.Value
        if headHideEnabled then startHeadHide() else stopHeadHide() end
    end)

    _G.__DragonOutfitStop = stopHeadHide
end)()


local KillerBoxes = {}
;(function()
    ----------------------------------------------------
    -- แท็บ นักฆ่า : วาปไปฆ่าทุกคน + ฮิตบล็อค
    -- ห่อในฟังก์ชันเพื่อไม่ให้กินโควตาตัวแปรของไฟล์หลัก
    ----------------------------------------------------
    local function newBox(name)
        local box = Tabs.Rage:AddLeftGroupbox(name)
        bigTitle(box, name)
        table.insert(KillerBoxes, box)
        return box
    end

    local function teamOf(p)
        return p:GetAttribute("TeamID") or (p.Team and p.Team.Name)
    end
    local function myChar()
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if c and h and r and h.Health > 0 then return c, h, r end
    end
    local function note(msg)
        pcall(function() Library:Notify(msg, 4) end)
    end

    -- ผู้รอดชีวิตที่ยังโจมตีได้ (ยังไม่หนี ไม่ล้ม ยังมีชีวิต)
    local function aliveSurvivors()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and teamOf(p) == "Survivor"
                and not p:GetAttribute("Escaped") and not p:GetAttribute("Downed") then
                local ch = p.Character
                local h = ch and ch:FindFirstChildOfClass("Humanoid")
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                if h and r and h.Health > 0 then
                    table.insert(list, { player = p, root = r })
                end
            end
        end
        return list
    end

    -- สั่งฟันหนึ่งครั้ง (เกมส่งแค่สัญญาณ KnifeSlashEvent ไปให้เซิร์ฟเวอร์ตัดสินเอง)
    local function slash()
        local c = myChar()
        local knife = c and c:FindFirstChild("Knife")
        local ev = knife and knife:FindFirstChild("KnifeSlashEvent")
        if ev then
            pcall(function() ev:FireServer() end)
            return true
        end
        return false
    end

    ----------------------------------------------------
    -- 1) วาปไปฆ่าทุกคน
    ----------------------------------------------------
    local KillBox = newBox("วาปไปฆ่าทุกคน")
    KillBox:AddToggle("KillAll", {
        Text = "วาปไปฆ่าทุกคน",
        Default = false,
        Tooltip = "ใช้ตอนเป็นนักฆ่าและถือมีด: วาปไปหาผู้รอดชีวิตทีละคน (คนที่ใกล้สุดก่อน) ฟันจนล้ม แล้วไปคนถัดไป วนจนไม่เหลือ เอาติ๊กออกเพื่อหยุด",
    })
    local killToken = 0
    Toggles.KillAll:OnChanged(function()
        killToken += 1
        local token = killToken
        if not Toggles.KillAll.Value then return end
        task.spawn(function()
            local warned = false
            while Toggles.KillAll.Value and token == killToken do
                local c, _, root = myChar()
                if not c then
                    task.wait(0.5)
                elseif teamOf(LocalPlayer) ~= "Killer" then
                    if not warned then warned = true; note("ใช้ได้เฉพาะตอนเป็นนักฆ่า") end
                    task.wait(1)
                elseif not c:FindFirstChild("Knife") then
                    if not warned then warned = true; note("ไม่พบมีดในมือ (ต้องถือมีดนักฆ่าอยู่)") end
                    task.wait(1)
                else
                    warned = false
                    local targets = aliveSurvivors()
                    if #targets == 0 then
                        task.wait(0.7)
                    else
                        -- เลือกคนที่ใกล้ที่สุด
                        table.sort(targets, function(a, b)
                            return (a.root.Position - root.Position).Magnitude < (b.root.Position - root.Position).Magnitude
                        end)
                        local t = targets[1]
                        local started = os.clock()
                        -- ตามติดเป้าหมายจนล้ม/หนี/ตาย หรือเกิน 4 วินาที (กันค้างกับคนที่ฟันไม่เข้า)
                        while Toggles.KillAll.Value and token == killToken and os.clock() - started < 4 do
                            local _, _, r = myChar()
                            local tp = t.player
                            local tr = t.root
                            if not r or not tr.Parent or tp:GetAttribute("Downed") or tp:GetAttribute("Escaped") then
                                break
                            end
                            local goal = tr.Position - tr.CFrame.LookVector * 2.5   -- ยืนด้านหลังเป้าหมาย
                            goal = Vector3.new(goal.X, tr.Position.Y, goal.Z)
                            local cf = CFrame.lookAt(goal, Vector3.new(tr.Position.X, goal.Y, tr.Position.Z))
                            r.AssemblyLinearVelocity = Vector3.zero
                            r.AssemblyAngularVelocity = Vector3.zero
                            pcall(function() r.Parent:PivotTo(cf) end)
                            slash()
                            task.wait(0.15)
                        end
                    end
                end
            end
        end)
    end)

    ----------------------------------------------------
    -- 2) ฮิตบล็อค : ขยายกล่องโดนตีของผู้รอดชีวิต ปรับ 1-100
    --    (ขยายเฉพาะในเครื่องเรา ใช้ตอนเป็นนักฆ่า ปิดแล้วคืนขนาดเดิม)
    ----------------------------------------------------
    local HitBox = newBox("ฮิตบล็อค")
    HitBox:AddToggle("HitboxOn", {
        Text = "ฮิตบล็อค",
        Default = false,
        Tooltip = "ขยายกล่องโดนตีของผู้รอดชีวิตให้ใหญ่ขึ้น (ขนาดตามช่องด้านล่าง) ใช้ตอนเป็นนักฆ่า",
    })
    HitBox:AddInput("HitboxSize", {
        Default = "15",
        Numeric = true,
        Finished = false,
        Text = "ขนาดฮิตบล็อค (พิมพ์ 1-100)",
        Placeholder = "พิมพ์ตัวเลข 1-100",
        Tooltip = "พิมพ์ตัวเลข 1 ถึง 100 (เกิน 100 จะถูกจำกัดที่ 100) เลขยิ่งมากกล่องยิ่งใหญ่",
    })

    local originals = setmetatable({}, { __mode = "k" })   -- [HumanoidRootPart] = ค่าเดิม
    local function restoreAll()
        for part, o in pairs(originals) do
            if part.Parent then
                pcall(function()
                    part.Size = o.Size
                    part.Transparency = o.Transparency
                    part.CanCollide = o.CanCollide
                    part.Massless = o.Massless
                end)
            end
            originals[part] = nil
        end
    end

    local function hitboxSize()
        local n = tonumber(Options.HitboxSize.Value) or 15
        return math.clamp(math.floor(n), 1, 100)
    end

    local hitConn
    Toggles.HitboxOn:OnChanged(function()
        if hitConn then hitConn:Disconnect(); hitConn = nil end
        if not Toggles.HitboxOn.Value then
            restoreAll()
            return
        end
        hitConn = RunService.Heartbeat:Connect(function()
            local isKiller = teamOf(LocalPlayer) == "Killer"
            local n = hitboxSize()
            local size = Vector3.new(n, n, n)
            for _, p in ipairs(Players:GetPlayers()) do
                local r = p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if r then
                    if isKiller and teamOf(p) == "Survivor" then
                        if not originals[r] then
                            originals[r] = {
                                Size = r.Size, Transparency = r.Transparency,
                                CanCollide = r.CanCollide, Massless = r.Massless,
                            }
                        end
                        r.Size = size
                        r.Transparency = 0.85
                        r.CanCollide = false
                        r.Massless = true
                    elseif originals[r] then
                        local o = originals[r]
                        originals[r] = nil
                        pcall(function()
                            r.Size = o.Size; r.Transparency = o.Transparency
                            r.CanCollide = o.CanCollide; r.Massless = o.Massless
                        end)
                    end
                end
            end
        end)
    end)

    Library:OnUnload(function()
        killToken += 1
        if hitConn then hitConn:Disconnect() end
        restoreAll()
    end)
end)()
for _, b in ipairs(KillerBoxes) do table.insert(OutfitBoxes, b) end
for _, b in ipairs(LightBoxes) do table.insert(OutfitBoxes, b) end   -- ให้ขยายตัวควบคุมเหมือนกล่องอื่น

--------------------------------------------------
-- ซ้ายบน : [อีเอสพีศัตรู | การตั้งค่าอีเอสพี]  (หน้าตา UI เท่านั้น)
--------------------------------------------------
local EspBox      = Tabs.Visuals:AddLeftTabbox()
local EnemyESP    = EspBox:AddTab("อีเอสพีศัตรู")
local ESPSettings = EspBox:AddTab("การตั้งค่าอีเอสพี")

EnemyESP:AddToggle("Nametags", { Text = "ป้ายชื่อ", Default = false })
    :AddColorPicker("NametagsColor", { Default = Color3.fromRGB(255, 255, 255), Title = "ป้ายชื่อ" })

EnemyESP:AddToggle("DisplayDistance", { Text = "แสดงระยะทาง", Default = false })

EnemyESP:AddToggle("Boxes", { Text = "กล่อง", Default = false })
    :AddColorPicker("BoxesColor", { Default = Color3.fromRGB(255, 255, 255), Title = "กล่อง" })
    :AddColorPicker("BoxesOutline", { Default = Color3.fromRGB(255, 255, 255), Title = "ขอบกล่อง" })

EnemyESP:AddToggle("Healthbars", { Text = "แถบสุขภาพ", Default = false })
    :AddColorPicker("HealthbarsColor", { Default = Color3.fromRGB(140, 170, 255), Title = "แถบสุขภาพ" })

EnemyESP:AddToggle("OffscreenArrows", { Text = "ลูกศรนอกจอ", Default = false })
    :AddColorPicker("OffscreenArrowsColor", { Default = Color3.fromRGB(255, 0, 255), Title = "ลูกศรนอกจอ" })

--------------------------------------------------
-- ซ้ายล่าง : [ท้องถิ่น | ศัตรู]
--------------------------------------------------
local ChamsBox = Tabs.Visuals:AddLeftTabbox()
local LocalTab = ChamsBox:AddTab("ท้องถิ่น")
local EnemyTab = ChamsBox:AddTab("ศัตรู")

LocalTab:AddToggle("GunChams", { Text = "กัน ชัมส์", Default = false })
    :AddColorPicker("GunChamsColor", { Default = Color3.fromRGB(110, 40, 255), Title = "กัน ชัมส์" })
LocalTab:AddSlider("GunChamsTransparency", {
    Text = "ความโปร่งใสของ Gun Chams", Default = 33, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

LocalTab:AddToggle("HandChams", { Text = "จามมือ", Default = false })
    :AddColorPicker("HandChamsColor", { Default = Color3.fromRGB(80, 30, 255), Title = "จามมือ" })
LocalTab:AddSlider("HandChamsTransparency", {
    Text = "ความโปร่งใสของ Hand Chams", Default = 33, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

LocalTab:AddToggle("VisualizeLocalPlayer", { Text = "เห็นภาพ LocalPlayer", Default = false })
    :AddColorPicker("VisualizeLocalPlayerColor", { Default = Color3.fromRGB(80, 30, 255), Title = "LocalPlayer" })
LocalTab:AddSlider("LocalPlayerTransparency", {
    Text = "ความโปร่งใสของ LocalPlayer", Default = 78, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

LocalTab:AddToggle("UseCustomCharacterModel", { Text = "ใช้โมเดลตัวละครแบบกำหนดเอง", Default = false })
LocalTab:AddDropdown("SelectedCharacterModel", {
    Text = "โมเดลตัวละครที่เลือก",
    Values = { "เสื้อคลุม (กำหนดเอง)" },
    Default = 1,
    Multi = false,
})
LocalTab:AddSlider("CharacterModelTransparency", {
    Text = "ความโปร่งใสของโมเดลตัวละคร", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

--------------------------------------------------
-- ขวาบน : ครอสแฮร์
--------------------------------------------------
local Crosshair = Tabs.Visuals:AddRightGroupbox("ครอสแฮร์")

Crosshair:AddToggle("EnableCrosshair", { Text = "เปิดใช้งาน Crosshair", Default = false })
    :AddColorPicker("CrosshairColor", { Default = Color3.fromRGB(140, 0, 255), Title = "Crosshair" })
Crosshair:AddToggle("AttachToMouse", { Text = "แนบไปกับเมาส์", Default = false })
Crosshair:AddToggle("ShowCrosshairDot", { Text = "แสดงจุดเล็ง", Default = false })
Crosshair:AddSlider("CrosshairSize", {
    Text = "ขนาดเป้าเล็ง", Default = 7, Min = 0, Max = 100, Rounding = 0, Suffix = "px",
})
Crosshair:AddSlider("CrosshairSpacing", {
    Text = "ระยะห่างของ Crosshair", Default = 2, Min = 0, Max = 20, Rounding = 0, Suffix = "px",
})

--------------------------------------------------
-- ขวาล่าง : [เรนเดอร์ | โลก]
--------------------------------------------------
local WorldBox  = Tabs.Visuals:AddRightTabbox()
local RenderTab = WorldBox:AddTab("เรนเดอร์")
local WorldTab  = WorldBox:AddTab("โลก")

RenderTab:AddToggle("ColorCorrection", { Text = "การแก้ไขสี", Default = false })
    :AddColorPicker("ColorCorrectionColor", { Default = Color3.fromRGB(170, 150, 220), Title = "การแก้ไขสี" })
RenderTab:AddSlider("Brightness", {
    Text = "ความสว่าง", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})
RenderTab:AddSlider("Contrast", {
    Text = "ตัดกัน", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})
RenderTab:AddSlider("Saturation", {
    Text = "ความอิ่มตัว", Default = 65, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

RenderTab:AddToggle("Bloom", { Text = "บลูม", Default = false })
RenderTab:AddSlider("BloomIntensity", { Text = "ความเข้ม", Default = 12, Min = 0, Max = 40, Rounding = 0 })
RenderTab:AddSlider("BloomSize",      { Text = "ขนาด",     Default = 24, Min = 0, Max = 56, Rounding = 0 })
RenderTab:AddSlider("BloomThreshold", { Text = "เกณฑ์",    Default = 8,  Min = 0, Max = 40, Rounding = 0 })

--------------------------------------------------
-- แท็บ การตั้งค่า : ล็อก UI + ปรับขนาด UI
--------------------------------------------------
local UIGroup = Tabs.Settings:AddLeftGroupbox("ตั้งค่า UI")

-- แผ่นโปร่งใสคลุมแถบชื่อ เพื่อกันการลากย้ายของ Linoria ตอนล็อก
local lockOverlay = Instance.new("TextButton")
lockOverlay.Name = "DRAGON_LockOverlay"
lockOverlay.Size = UDim2.new(1, 0, 0, 26)
lockOverlay.BackgroundTransparency = 1
lockOverlay.Text = ""
lockOverlay.AutoButtonColor = false
lockOverlay.Active = true
lockOverlay.ZIndex = 1000
lockOverlay.Visible = false
if Window.Holder then lockOverlay.Parent = Window.Holder end

UIGroup:AddToggle("LockUI", { Text = "ล็อก UI (กันเผลอลากย้าย)", Default = false })
Toggles.LockUI:OnChanged(function()
    lockOverlay.Visible = Toggles.LockUI.Value
end)

UIGroup:AddToggle("MoveMode", {
    Text = "โหมดย้ายหน้าต่าง (ลากนิ้วตรงไหนก็ได้)",
    Default = false,
    Tooltip = "เปิดแล้วลากนิ้วที่ไหนบนจอก็ย้ายเมนูได้ ย้ายเสร็จให้ปิดกลับ (กล้องอาจหมุนตามตอนลาก)",
})
Toggles.MoveMode:OnChanged(function()
    DragAPI.moveMode = Toggles.MoveMode.Value
end)

UIGroup:AddSlider("UISize", {
    Text = "ขนาด UI", Default = uiScale, Min = 0.5, Max = 2, Rounding = 2, Suffix = "x",
})
Options.UISize:OnChanged(function()
    uiScale = Options.UISize.Value
    if scaleObj then scaleObj.Scale = uiScale end
end)

UIGroup:AddButton({
    Text = "รีเซ็ตขนาด / ตำแหน่ง",
    Func = function()
        Options.UISize:SetValue(defaultScale)
        if Window.Holder then Window.Holder.Position = UDim2.fromScale(0.5, 0.5) end
    end,
})

--------------------------------------------------
-- แท็บ การตั้งค่า (ขวา) : สี UI + สายรุ้ง / เคอร์เซอร์เมาส์
--------------------------------------------------
local ColorBox = Tabs.Settings:AddRightGroupbox("สี UI")

-- sat/val = ความสดและความสว่างของสายรุ้งของสีนั้น (พื้นหลังจะเข้มกว่าเพื่อให้ยังอ่านออก)
local UI_COLOR_DEFS = {
    { key = "Accent",     text = "สีเน้น",       prop = "AccentColor",     sat = 1,    val = 1    },
    { key = "Main",       text = "สีกล่อง/ปุ่ม",  prop = "MainColor",       sat = 1,    val = 0.30 },
    { key = "Background", text = "สีพื้นหลัง",   prop = "BackgroundColor", sat = 1,    val = 0.18 },
    { key = "Outline",    text = "สีขอบ",        prop = "OutlineColor",    sat = 1,    val = 0.80 },
    { key = "Font",       text = "สีตัวหนังสือ",  prop = "FontColor",       sat = 0.45, val = 1    },
}
local uiColorDefaults = {}

for _, def in ipairs(UI_COLOR_DEFS) do
    uiColorDefaults[def.prop] = Library[def.prop]
    ColorBox:AddLabel(def.text):AddColorPicker("UIColor_" .. def.key, {
        Default = Library[def.prop],
        Title = def.text,
    })
    ColorBox:AddToggle("UIRainbow_" .. def.key, { Text = "สายรุ้ง: " .. def.text, Default = false })
end

ColorBox:AddSlider("RainbowSpeed", {
    Text = "ความเร็วสายรุ้ง", Default = 5, Min = 1, Max = 30, Rounding = 0,
})

local applyUIColors   -- กำหนดค่าจริงด้านล่างในส่วนฟังก์ชัน
ColorBox:AddButton({
    Text = "รีเซ็ตสี UI",
    Func = function()
        for _, def in ipairs(UI_COLOR_DEFS) do
            Toggles["UIRainbow_" .. def.key]:SetValue(false)
            Options["UIColor_" .. def.key]:SetValueRGB(uiColorDefaults[def.prop])
        end
        applyUIColors()
    end,
})

local CursorBox = Tabs.Settings:AddRightGroupbox("เคอร์เซอร์เมาส์")
CursorBox:AddLabel("สีเคอร์เซอร์"):AddColorPicker("CursorColor", {
    Default = Library.AccentColor,
    Title = "สีเคอร์เซอร์",
})
CursorBox:AddToggle("CursorRainbow", { Text = "สายรุ้งเคอร์เซอร์", Default = false })

--------------------------------------------------
-- ขยายปุ่ม/ช่องกดของ Linoria ให้กดง่ายขึ้น (ทำหลังสร้างเมนูครบแล้ว)
--  - ช่องติ๊ก 13px -> 24px, ปุ่ม/ช่องพิมพ์/ดรอปดาวน์ 20px -> 32px, แถบเลื่อน 13px -> 22px
--  - ขยายพื้นที่แตะของข้อความหลังช่องติ๊กด้วย แล้วคำนวณความสูงกล่องใหม่
--  - ใส่ pcall ไว้ทั้งหมด ถ้าโครงสร้าง Linoria ต่างไปแค่ไม่ขยาย เมนูยังใช้ได้ปกติ
--------------------------------------------------
local function enlargeControls()
    local BOX, ROW, SLIDER, TEXT = 24, 32, 22, 18
    local holder = Window.Holder
    if not holder then return end

    local function inContainer(d)
        return d.Parent and d.Parent:FindFirstChildOfClass("UIListLayout") ~= nil
    end

    for _, d in ipairs(holder:GetDescendants()) do
        if d:IsA("Frame") and inContainer(d) then
            local sz = d.Size
            if sz == UDim2.new(0, 13, 0, 13) then
                d.Size = UDim2.new(0, BOX, 0, BOX)
                for _, c in ipairs(d:GetChildren()) do
                    if c:IsA("TextLabel") then
                        c.TextSize = TEXT
                    elseif c:IsA("Frame") and c.Size.X.Offset == 170 then
                        c.Size = UDim2.new(0, 240, 1, 0)   -- พื้นที่แตะของแถว
                    end
                end
            elseif sz == UDim2.new(1, -4, 0, 20) or sz == UDim2.new(1, 0, 0, 20) then
                d.Size = UDim2.new(sz.X.Scale, sz.X.Offset, 0, ROW)
                for _, c in ipairs(d:GetDescendants()) do
                    if c:IsA("TextLabel") or c:IsA("TextBox") or c:IsA("TextButton") then
                        c.TextSize = TEXT
                    end
                end
            elseif sz == UDim2.new(1, -4, 0, 13) then
                d.Size = UDim2.new(1, -4, 0, SLIDER)
                for _, c in ipairs(d:GetDescendants()) do
                    if c:IsA("TextLabel") then c.TextSize = 16 end
                end
            end
        end
    end

    for _, box in ipairs({
        FarmBox, PlayerBox, WalkBox, FlyBox, TPBox, MainESP, EnemyESP, ESPSettings, LocalTab, EnemyTab,
        Crosshair, RenderTab, WorldTab, UIGroup, ColorBox, CursorBox, table.unpack(OutfitBoxes),
    }) do
        pcall(function() box:Resize() end)
    end
end
pcall(enlargeControls)

--==================================================
-- ฟังก์ชันการทำงาน
--==================================================
local connections, cleanups = {}, {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(connections, c)
    return c
end

--------------------------------------------------
-- Crosshair (ใช้ Drawing API)
--------------------------------------------------
local lines = {}
for i = 1, 4 do
    local l = Drawing.new("Line")
    l.Thickness = 1.5
    l.Visible = false
    lines[i] = l
end
local dot = Drawing.new("Circle")
dot.Radius = 2
dot.Filled = true
dot.NumSides = 16
dot.Visible = false

connect(RunService.RenderStepped, function()
    if not Toggles.EnableCrosshair.Value then
        for _, l in ipairs(lines) do l.Visible = false end
        dot.Visible = false
        return
    end

    local center = Toggles.AttachToMouse.Value
        and UserInputService:GetMouseLocation()
        or (Camera.ViewportSize / 2)

    local size  = Options.CrosshairSize.Value
    local gap   = Options.CrosshairSpacing.Value
    local color = Options.CrosshairColor.Value

    local dirs = { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }
    for i, d in ipairs(dirs) do
        local l = lines[i]
        l.From = center + d * gap
        l.To   = center + d * (gap + size)
        l.Color = color
        l.Visible = size > 0
    end

    dot.Position = center
    dot.Color = color
    dot.Visible = Toggles.ShowCrosshairDot.Value
end)

table.insert(cleanups, function()
    for _, l in ipairs(lines) do l:Remove() end
    dot:Remove()
end)

--------------------------------------------------
-- Color Correction + Bloom (Lighting)
--------------------------------------------------
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "UI_ColorCorrection"
cc.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "UI_Bloom"
bloom.Parent = Lighting

local function updateRender()
    cc.Enabled = Toggles.ColorCorrection.Value
    cc.Brightness = Options.Brightness.Value / 100
    cc.Contrast   = Options.Contrast.Value / 100
    cc.Saturation = Options.Saturation.Value / 100
    cc.TintColor  = Options.ColorCorrectionColor.Value

    bloom.Enabled   = Toggles.Bloom.Value
    bloom.Intensity = Options.BloomIntensity.Value / 10
    bloom.Size      = Options.BloomSize.Value
    bloom.Threshold = Options.BloomThreshold.Value / 10
end

for _, id in ipairs({ "ColorCorrection", "Bloom" }) do
    Toggles[id]:OnChanged(updateRender)
end
for _, id in ipairs({ "Brightness", "Contrast", "Saturation", "ColorCorrectionColor",
                      "BloomIntensity", "BloomSize", "BloomThreshold" }) do
    Options[id]:OnChanged(updateRender)
end
updateRender()

table.insert(cleanups, function()
    cc:Destroy()
    bloom:Destroy()
end)

--------------------------------------------------
-- Gun Chams / Hand Chams (viewmodel ของตัวเองบน Camera)
--------------------------------------------------
local original = setmetatable({}, { __mode = "k" })

local function isHandPart(part)
    local m = part:FindFirstAncestorWhichIsA("Model")
    while m do
        if m.Name:lower():find("arm") or m.Name:lower():find("hand") then return true end
        m = m:FindFirstAncestorWhichIsA("Model")
    end
    return false
end

local function paint(part, enabled, color, transparency)
    if enabled then
        if not original[part] then
            original[part] = { part.Material, part.Color, part.Transparency }
        end
        part.Material = Enum.Material.ForceField
        part.Color = color
        part.Transparency = transparency
    elseif original[part] then
        local o = original[part]
        part.Material, part.Color, part.Transparency = o[1], o[2], o[3]
        original[part] = nil
    end
end

local chamAcc = 0
connect(RunService.RenderStepped, function(dt)
    chamAcc += dt
    if chamAcc < 0.25 then return end   -- เดิมไล่ทุกชิ้นส่วนบนกล้องทุกเฟรม ทำให้เกมหน่วง
    chamAcc = 0
    for _, obj in ipairs(Camera:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
            if isHandPart(obj) then
                paint(obj, Toggles.HandChams.Value,
                    Options.HandChamsColor.Value, Options.HandChamsTransparency.Value / 100)
            else
                paint(obj, Toggles.GunChams.Value,
                    Options.GunChamsColor.Value, Options.GunChamsTransparency.Value / 100)
            end
        end
    end
end)

table.insert(cleanups, function()
    for part, o in pairs(original) do
        if part and part.Parent then
            part.Material, part.Color, part.Transparency = o[1], o[2], o[3]
        end
    end
end)

--------------------------------------------------
-- Visualize LocalPlayer (Highlight บนตัวละครตัวเอง)
--------------------------------------------------
local hl = Instance.new("Highlight")
hl.Name = "UI_LocalHighlight"
hl.DepthMode = Enum.HighlightDepthMode.Occluded
hl.OutlineTransparency = 1

connect(RunService.RenderStepped, function()
    local char = LocalPlayer.Character
    if Toggles.VisualizeLocalPlayer.Value and char then
        hl.Adornee = char
        hl.Parent = char
        hl.FillColor = Options.VisualizeLocalPlayerColor.Value
        hl.FillTransparency = Options.LocalPlayerTransparency.Value / 100
        hl.Enabled = true
    else
        hl.Enabled = false
    end
end)
table.insert(cleanups, function() hl:Destroy() end)

--------------------------------------------------
-- บินเก็บของ (แท็บ หน้าหลัก)
--  - ของในเกมคือโมเดลที่มีแท็ก "Loot" และมีพาร์ท "Border" เกมนับว่าเก็บเมื่อตัวละครแตะ Border
--    (เกมนี้ฝั่งฆาตกรจะไม่มีของให้เก็บ จึงทำงานเฉพาะตอนเป็นผู้รอดชีวิต)
--  - บินตรงไปหา Border ของที่ใกล้ที่สุดด้วยความเร็วที่เลือก ทะลุกำแพงได้ (ปิดการชนชั่วคราว)
--    พอเก็บแล้วไปชิ้นถัดไปทันที ถ้าถึงแล้วเก็บไม่ติดเกิน 1.2 วิ จะข้ามชิ้นนั้น 8 วิ
--  - ไม่บินตอนล้ม / ติดกับดัก / โดนอุ้ม และคืนค่าการชนให้เองเมื่อปิดปุ่มหรือไม่มีของเหลือ
--  - ถ้าใช้กับเกมอื่นที่ของไม่ได้ใช้แท็ก "Loot" ต้องแก้ GetTagged("Loot") และชื่อพาร์ท "Border"
--------------------------------------------------
do
    local CollectionService = game:GetService("CollectionService")

    local target                -- Border ของที่กำลังบินไปหา
    local arrivedAt             -- เวลาที่ไปถึงเป้าหมาย (รอให้เกมนับว่าเก็บแล้ว)
    local skip = {}             -- [Border] = เวลาที่ลองใหม่ได้
    local savedCollide = {}     -- [BasePart] = ค่า CanCollide เดิม
    local noclipOn = false

    local function flySpeed()
        local v = Options.FlyLootSpeed and Options.FlyLootSpeed.Value
        return tonumber(tostring(v):match("%d+")) or 100
    end

    local function lootValid(border)
        if not border or not border.Parent then return false end
        local loot = border.Parent
        return loot:IsDescendantOf(workspace) and not loot:GetAttribute("CollectedLocally")
    end

    local function pickTarget(root)
        local best, bestDist
        for _, loot in ipairs(CollectionService:GetTagged("Loot")) do
            if loot:IsA("Model") and loot:IsDescendantOf(workspace)
                and not loot:GetAttribute("CollectedLocally") then
                local border = loot:FindFirstChild("Border")
                if border and border:IsA("BasePart") and (skip[border] or 0) <= os.clock() then
                    local d = (border.Position - root.Position).Magnitude
                    if not bestDist or d < bestDist then
                        best, bestDist = border, d
                    end
                end
            end
        end
        return best
    end

    local function setNoclip(char, on)
        if on then
            if not char then return end
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    if savedCollide[part] == nil then savedCollide[part] = part.CanCollide end
                    part.CanCollide = false
                end
            end
            noclipOn = true
        elseif noclipOn then
            for part, was in pairs(savedCollide) do
                if part and part.Parent then part.CanCollide = was end
                savedCollide[part] = nil
            end
            noclipOn = false
        end
    end

    connect(RunService.Heartbeat, function(dt)
        dt = math.min(dt, 0.1)   -- กันกระโดดไกลตอนเฟรมสะดุด

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum  = char and char:FindFirstChildOfClass("Humanoid")

        local active = Toggles.FlyLoot.Value
            and root and hum and hum.Health > 0
            and LocalPlayer:GetAttribute("TeamID") ~= "Killer"
            and not LocalPlayer:GetAttribute("Downed")
            and not LocalPlayer:GetAttribute("IsTrapped")
            and not LocalPlayer:GetAttribute("HeldByPlayer")

        if not active then
            target, arrivedAt = nil, nil
            setNoclip(char, false)
            return
        end

        if target and not lootValid(target) then
            target, arrivedAt = nil, nil
        end
        if not target then
            target = pickTarget(root)
            arrivedAt = nil
            if not target then
                setNoclip(char, false)   -- ไม่มีของเหลือ: คืนการชนกันตกพื้น
                return
            end
        end

        setNoclip(char, true)

        local pos = target.Position
        local delta = pos - root.Position
        local dist = delta.Magnitude
        local step = flySpeed() * dt
        local keepRot = root.CFrame - root.CFrame.Position

        if dist <= math.max(step, 1.5) then
            -- ถึงแล้ว: วางทับ Border เพื่อให้เกมนับว่าแตะ
            root.CFrame = CFrame.new(pos) * keepRot
            root.AssemblyLinearVelocity = Vector3.zero
            if not arrivedAt then
                arrivedAt = os.clock()
                if firetouchinterest then
                    pcall(function()
                        firetouchinterest(root, target, 0)
                        firetouchinterest(root, target, 1)
                    end)
                end
            elseif os.clock() - arrivedAt > 1.2 then
                skip[target] = os.clock() + 8   -- เก็บไม่ติด ข้ามไปก่อน
                target, arrivedAt = nil, nil
            end
        else
            root.CFrame = CFrame.new(root.Position + delta.Unit * step) * keepRot
            root.AssemblyLinearVelocity = Vector3.zero   -- ไม่ให้แรงโน้มถ่วงดึงลง
            arrivedAt = nil
        end
    end)

    table.insert(cleanups, function()
        setNoclip(LocalPlayer.Character, false)
    end)
end

--------------------------------------------------
-- มอง (ESP บทบาทผู้เล่น) : ไฮไลท์ทะลุกำแพงตามบทบาท
--  - บทบาทอ่านจาก Attribute "TeamID" ของผู้เล่น (Killer / Survivor) และ "Downed" ของคนล้ม
--  - นักฆ่า = แดง / ผู้รอดชีวิต = น้ำเงิน / คนล้ม = เหลือง
--  - คนที่ไม่ได้อยู่ในรอบ (ล็อบบี้) และคนที่หนีออกจากแมพแล้ว จะไม่มีไฮไลท์
--  - ไฮไลท์วางในที่ซ่อนของตัวรันสคริปต์ ปิดปุ่มแล้วลบหมดทันที
--------------------------------------------------
do
    local ROLE_COLORS = {
        Killer   = Color3.fromRGB(255, 40, 40),
        Survivor = Color3.fromRGB(40, 110, 255),
        Downed   = Color3.fromRGB(255, 215, 40),
    }
    local folder
    local highlights = {}   -- [Player] = Highlight
    local acc = 0

    local function getFolder()
        if folder and folder.Parent then return folder end
        local f = Instance.new("Folder")
        f.Name = "DragonRoleESP"
        local ok = pcall(function()
            f.Parent = (gethui and gethui()) or game:GetService("CoreGui")
        end)
        if not ok or not f.Parent then
            f.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end
        folder = f
        return f
    end

    local function clear(p)
        local h = highlights[p]
        highlights[p] = nil
        if h then pcall(function() h:Destroy() end) end
    end

    local function clearAll()
        for p in pairs(highlights) do
            clear(p)
        end
        if folder then
            pcall(function() folder:Destroy() end)
            folder = nil
        end
    end

    local function roleOf(p)
        local team = p:GetAttribute("TeamID") or (p.Team and p.Team.Name)
        if team == "Killer" then return "Killer" end
        if team == "Survivor" then
            if p:GetAttribute("Escaped") then return nil end
            if p:GetAttribute("Downed") then return "Downed" end
            return "Survivor"
        end
        return nil
    end

    connect(RunService.Heartbeat, function(dt)
        acc += dt
        if acc < 0.2 then return end
        acc = 0

        if not Toggles.RoleESP.Value then
            if next(highlights) or folder then clearAll() end
            return
        end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local char = p.Character
                local role = char and char.Parent and roleOf(p)
                if role then
                    local h = highlights[p]
                    if not h or not h.Parent then
                        h = Instance.new("Highlight")
                        h.Name = "RoleESP"
                        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        h.FillTransparency = 0.5
                        h.OutlineTransparency = 0
                        h.Parent = getFolder()
                        highlights[p] = h
                    end
                    if h.Adornee ~= char then h.Adornee = char end   -- ตัวละครใหม่ (รีสปอน)
                    local c = ROLE_COLORS[role]
                    h.FillColor = c
                    h.OutlineColor = c
                else
                    clear(p)
                end
            end
        end

        for p in pairs(highlights) do
            if not p.Parent then clear(p) end   -- คนที่ออกจากเกมไปแล้ว
        end
    end)

    table.insert(cleanups, clearAll)
end

--------------------------------------------------
-- มองชื่อผู้เล่น : ชื่อเหนือหัวทะลุกำแพง สีตามบทบาท
--  - ผู้รอดชีวิต = น้ำเงิน / นักฆ่า = แดง (อ่านจาก Attribute "TeamID" ของผู้เล่น)
--  - คนที่ไม่ได้อยู่ในรอบ (ล็อบบี้) และคนที่หนีออกจากแมพแล้ว จะไม่มีป้ายชื่อ
--  - ป้ายวางในที่ซ่อนของตัวรันสคริปต์ ปิดปุ่มแล้วลบหมดทันที
--------------------------------------------------
do
    local NAME_COLORS = {
        Killer   = Color3.fromRGB(255, 40, 40),
        Survivor = Color3.fromRGB(40, 110, 255),
    }
    local folder
    local guis = {}   -- [Player] = { gui, label }
    local acc = 0

    local function getFolder()
        if folder and folder.Parent then return folder end
        local f = Instance.new("Folder")
        f.Name = "DragonNameESP"
        local ok = pcall(function()
            f.Parent = (gethui and gethui()) or game:GetService("CoreGui")
        end)
        if not ok or not f.Parent then
            f.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end
        folder = f
        return f
    end

    local function makeGui()
        local gui = Instance.new("BillboardGui")
        gui.Name = "RoleName"
        gui.AlwaysOnTop = true
        gui.Size = UDim2.fromOffset(180, 28)
        gui.StudsOffset = Vector3.new(0, 3, 0)
        gui.MaxDistance = 2000
        local label = Instance.new("TextLabel")
        label.Name = "Label"
        label.BackgroundTransparency = 1
        label.Size = UDim2.fromScale(1, 1)
        label.Font = Enum.Font.SourceSansBold
        label.TextSize = 18
        label.TextStrokeTransparency = 0
        label.Parent = gui
        gui.Parent = getFolder()
        return { gui = gui, label = label }
    end

    local function clear(p)
        local d = guis[p]
        guis[p] = nil
        if d and d.gui then pcall(function() d.gui:Destroy() end) end
    end

    local function clearAll()
        for p in pairs(guis) do
            clear(p)
        end
        if folder then
            pcall(function() folder:Destroy() end)
            folder = nil
        end
    end

    local function roleOf(p)
        local team = p:GetAttribute("TeamID") or (p.Team and p.Team.Name)
        if team == "Killer" then return "Killer" end
        if team == "Survivor" and not p:GetAttribute("Escaped") then return "Survivor" end
        return nil
    end

    connect(RunService.Heartbeat, function(dt)
        acc += dt
        if acc < 0.2 then return end
        acc = 0

        if not Toggles.NameRoleESP.Value then
            if next(guis) or folder then clearAll() end
            return
        end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local char = p.Character
                local adornee = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
                local role = adornee and roleOf(p)
                if role then
                    local d = guis[p]
                    if not d or not d.gui.Parent then
                        d = makeGui()
                        guis[p] = d
                    end
                    if d.gui.Adornee ~= adornee then d.gui.Adornee = adornee end   -- ตัวละครใหม่ (รีสปอน)
                    d.label.Text = p.DisplayName
                    d.label.TextColor3 = NAME_COLORS[role]
                else
                    clear(p)
                end
            end
        end

        for p in pairs(guis) do
            if not p.Parent then clear(p) end   -- คนที่ออกจากเกมไปแล้ว
        end
    end)

    table.insert(cleanups, clearAll)
end

--------------------------------------------------
-- วิ่งเร็ว (แท็บ หน้าหลัก > ผู้เล่น)
--  - เกมตั้ง Humanoid.WalkSpeed จากฝั่งเครื่องเราเอง (ตอนคลาน/ฟื้น) จึงตั้งซ้ำทุกเฟรมตอนเปิดเพื่อกันถูกเขียนทับ
--  - ค่าที่พิมพ์ถูกจำกัดที่ 1-1000 ถ้าพิมพ์ผิด/ว่าง ใช้ค่าล่าสุดที่ถูกต้อง
--  - ปิดปุ่มแล้วคืนความเร็วเดิม (ค่าจาก Attribute "WalkSpeed" ของเกม หรือค่าที่จำไว้ตอนเปิด)
--------------------------------------------------
do
    local lastValid = 50
    local appliedHum, savedSpeed

    local function targetSpeed()
        local n = tonumber(Options.SpeedValue and Options.SpeedValue.Value)
        if n then lastValid = math.clamp(n, 1, 1000) end
        return lastValid
    end

    local function restore()
        if appliedHum and appliedHum.Parent then
            local base = LocalPlayer:GetAttribute("WalkSpeed")
            if type(base) ~= "number" then base = savedSpeed end
            if type(base) ~= "number" then base = 16 end
            appliedHum.WalkSpeed = base
        end
        appliedHum, savedSpeed = nil, nil
    end

    connect(RunService.Heartbeat, function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local on = Toggles.SpeedHack.Value and hum and hum.Health > 0

        if not on then
            if appliedHum then restore() end
            return
        end

        if appliedHum ~= hum then
            if appliedHum then restore() end      -- ตัวละครใหม่ (รีสปอน)
            appliedHum, savedSpeed = hum, hum.WalkSpeed
        end

        local v = targetSpeed()
        if hum.WalkSpeed ~= v then hum.WalkSpeed = v end
    end)

    table.insert(cleanups, restore)
end

--------------------------------------------------
-- เดินทะลุ (แท็บ หน้าหลัก > เดินทะลุ)
--  - ปิดการชน (CanCollide) ของทุกชิ้นส่วนตัวละครทุกเฟรมฟิสิกส์ (Stepped) เพราะเกม/Humanoid ชอบเปิดคืน
--  - จำค่าเดิมของแต่ละชิ้นไว้ ปิดปุ่มแล้วคืนให้เหมือนเดิม ไม่ใช่เปิดชนทุกชิ้นมั่ว ๆ
--  - ยังยืนบนพื้นได้ปกติ (Humanoid ตรวจพื้นด้วยการยิงเรย์ ไม่ได้ใช้การชนของตัวละคร)
--------------------------------------------------
do
    local saved = {}      -- [BasePart] = CanCollide เดิม
    local active = false

    local function restore()
        for part, was in pairs(saved) do
            if part and part.Parent then part.CanCollide = was end
            saved[part] = nil
        end
        active = false
    end

    connect(RunService.Stepped, function()
        local char = LocalPlayer.Character
        if Toggles.WalkThrough.Value and char then
            active = true
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    if saved[part] == nil then saved[part] = part.CanCollide end
                    if part.CanCollide then part.CanCollide = false end
                end
            end
        elseif active then
            restore()
        end
    end)

    table.insert(cleanups, restore)
end

--------------------------------------------------
-- กระโดด×2 (แท็บ หน้าหลัก > ผู้เล่น)
--  - เกมคุมการกระโดดเองทั้งหมด (ตั้ง JumpHeight ตอนกดกระโดด) และเปิดสองครั้งให้เฉพาะคนที่มี Gamepass
--    จึงทำกระโดดครั้งที่สองของเราเอง: กดกระโดดตอนอยู่กลางอากาศ -> ดันตัวขึ้นด้วยความสูง 7.2 (ค่าเดียวกับกระโดดที่สองของเกม)
--  - ใช้ได้ 1 ครั้งต่อการลอย แตะพื้นแล้วได้ใหม่ / ไม่ทำงานตอนคลาน ล้ม ติดกับดัก โดนอุ้ม
--  - กระโดดครั้งที่ 2 เล่นท่าตีลังกา (front_flip) เหมือนที่เกมทำ
--  - ถ้าเกมเปิดกระโดดสองครั้งให้อยู่แล้ว (Settings.double_jump) จะปล่อยให้ระบบของเกมทำ ไม่ซ้อนเป็นสามครั้ง
--------------------------------------------------
do
    local DOUBLE_JUMP_HEIGHT = 7.2
    local extraReady = true
    local lastGround = os.clock()

    local function gameHasDoubleJump()
        local ok, v = pcall(function()
            local s = LocalPlayer:FindFirstChild("Settings")
            return s and s:GetAttribute("double_jump")
        end)
        return ok and v and true or false
    end

    local function getParts()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        return hum, root
    end

    -- ท่าตีลังกาหน้า: เกมเล่นแอนิเมชัน ReplicatedStorage.Assets.Animations.front_flip ตอนกระโดดครั้งที่ 2
    -- (โหลดผ่าน Animator ของตัวละครแล้วเก็บไว้ใช้ซ้ำ โหลดใหม่เมื่อเปลี่ยนตัวละคร)
    local flipTrack, flipChar
    local function playFlip(hum)
        pcall(function()
            local char = hum.Parent
            if not flipTrack or flipChar ~= char then
                local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
                local anims = assets and assets:FindFirstChild("Animations")
                local anim = anims and anims:FindFirstChild("front_flip")
                local animator = hum:FindFirstChildOfClass("Animator")
                if not anim or not animator then return end
                flipTrack = animator:LoadAnimation(anim)
                flipChar = char
            end
            flipTrack:Play()
        end)
    end

    connect(RunService.Heartbeat, function()
        local hum = getParts()
        if hum and hum.Health > 0 and hum.FloorMaterial ~= Enum.Material.Air then
            extraReady = true
            lastGround = os.clock()
        end
    end)

    connect(UserInputService.JumpRequest, function()
        if not Toggles.DoubleJump.Value then return end

        local hum, root = getParts()
        if not hum or not root or hum.Health <= 0 then return end
        if gameHasDoubleJump() then return end
        if LocalPlayer:GetAttribute("Crawling") or LocalPlayer:GetAttribute("Downed")
            or LocalPlayer:GetAttribute("IsTrapped") or LocalPlayer:GetAttribute("HeldByPlayer") then
            return
        end

        local state = hum:GetState()
        if state ~= Enum.HumanoidStateType.Freefall and state ~= Enum.HumanoidStateType.Jumping then return end
        if hum.FloorMaterial ~= Enum.Material.Air then return end
        if not extraReady or os.clock() - lastGround < 0.15 then return end

        extraReady = false
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * workspace.Gravity * DOUBLE_JUMP_HEIGHT), v.Z)
        playFlip(hum)   -- ตีลังกาเหมือนกระโดดครั้งที่ 2 ของเกม
    end)
end

--------------------------------------------------
-- บิน (แท็บ หน้าหลัก > บิน)
--  - ทิศบิน = ทิศที่กล้องหัน x ทิศที่ดันจอยเดิน (ดันหน้า = บินไปทางที่กล้องมอง รวมก้ม/เงย, ดันข้าง = เลื่อนข้าง)
--  - กดปุ่มกระโดดค้าง (หรือ Space) = พุ่งขึ้น / Ctrl ซ้าย = ลง / ปล่อยจอยแล้วลอยนิ่ง
--  - เลื่อนตัวด้วย CFrame ทุกเฟรม ตั้งความเร็วฟิสิกส์เป็น 0 เพื่อไม่ให้แรงโน้มถ่วงดึง (วิธีเดียวกับบินเก็บของ)
--  - เปิด PlatformStand ระหว่างบิน กันตัวละครเดินซ้อนกับการบิน ปิดปุ่มแล้วคืนค่าให้เอง
--  - ไม่ทำงานตอนล้ม / ติดกับดัก / โดนอุ้ม และไม่ทำงานซ้อนตอนเปิด "บินเก็บของอัตโนมัติ"
--------------------------------------------------
do
    local lastValid = 60
    local flyingHum

    local function flySpeedValue()
        local n = tonumber(Options.FlySpeedValue and Options.FlySpeedValue.Value)
        if n then lastValid = math.clamp(n, 1, 1000) end
        return lastValid
    end

    local function stopFlying()
        if flyingHum and flyingHum.Parent then
            flyingHum.PlatformStand = false
        end
        flyingHum = nil
    end

    connect(RunService.Heartbeat, function(dt)
        dt = math.min(dt, 0.1)

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum  = char and char:FindFirstChildOfClass("Humanoid")

        local active = Toggles.FlyMode.Value
            and root and hum and hum.Health > 0
            and not Toggles.FlyLoot.Value
            and not LocalPlayer:GetAttribute("Downed")
            and not LocalPlayer:GetAttribute("IsTrapped")
            and not LocalPlayer:GetAttribute("HeldByPlayer")

        if not active then
            if flyingHum then stopFlying() end
            return
        end

        if flyingHum ~= hum then
            if flyingHum then stopFlying() end     -- ตัวละครใหม่ (รีสปอน)
            flyingHum = hum
        end
        hum.PlatformStand = true

        local cam = workspace.CurrentCamera
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local dir = Vector3.zero

        local md = hum.MoveDirection
        if md.Magnitude > 0.05 then
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude > 0.01 and flatRight.Magnitude > 0.01 then
                local fwd  = md:Dot(flatLook.Unit)
                local side = md:Dot(flatRight.Unit)
                dir = look * fwd + right * side
            end
        end

        if hum.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            dir += Vector3.new(0, 1, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
            dir -= Vector3.new(0, 1, 0)
        end

        if dir.Magnitude > 1 then dir = dir.Unit end

        local keepRot = root.CFrame - root.CFrame.Position
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        if dir.Magnitude > 0.01 then
            root.CFrame = CFrame.new(root.Position + dir * flySpeedValue() * dt) * keepRot
        end
    end)

    table.insert(cleanups, stopFlying)
end

--------------------------------------------------
-- มองทางออก (แท็บ หน้าหลัก > ESP > มองทางออก)
--  - ประตูทางออกของเกมคือโมเดลที่มีแท็ก "Exit" ใส่ไฮไลท์สีขาวมองทะลุกำแพง
--  - ถ้าประตูยังไม่โหลดในฉาก (ไกลมาก) จะไปปรากฏเองตอนโหลดเสร็จ
--------------------------------------------------
do
    local CollectionService = game:GetService("CollectionService")
    local folder
    local highlights = {}   -- [Instance] = Highlight
    local acc = 0

    local function getFolder()
        if folder and folder.Parent then return folder end
        local f = Instance.new("Folder")
        f.Name = "DragonExitESP"
        local ok = pcall(function()
            f.Parent = (gethui and gethui()) or game:GetService("CoreGui")
        end)
        if not ok or not f.Parent then
            f.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end
        folder = f
        return f
    end

    local function clearAll()
        for m, h in pairs(highlights) do
            highlights[m] = nil
            pcall(function() h:Destroy() end)
        end
        if folder then
            pcall(function() folder:Destroy() end)
            folder = nil
        end
    end

    connect(RunService.Heartbeat, function(dt)
        acc += dt
        if acc < 0.5 then return end
        acc = 0

        if not Toggles.ExitESP.Value then
            if next(highlights) or folder then clearAll() end
            return
        end

        local seen = {}
        for _, m in ipairs(CollectionService:GetTagged("Exit")) do
            if m.Parent then
                seen[m] = true
                local h = highlights[m]
                if not h or not h.Parent then
                    h = Instance.new("Highlight")
                    h.Name = "ExitESP"
                    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    h.FillColor = Color3.fromRGB(255, 255, 255)
                    h.OutlineColor = Color3.fromRGB(255, 255, 255)
                    h.FillTransparency = 0.5
                    h.OutlineTransparency = 0
                    h.Parent = getFolder()
                    highlights[m] = h
                end
                if h.Adornee ~= m then h.Adornee = m end
            end
        end
        for m, h in pairs(highlights) do
            if not seen[m] then
                highlights[m] = nil
                pcall(function() h:Destroy() end)
            end
        end
    end)

    table.insert(cleanups, clearAll)
end

--------------------------------------------------
-- สี UI + สายรุ้ง
--  - ตั้งค่าผ่าน Library.*Color แล้วสั่ง UpdateColorsUsingRegistry (วิธีเดียวกับ ThemeManager ของ Linoria)
--  - สายรุ้งอัปเดตประมาณ 20 ครั้ง/วินาที เพื่อไม่ให้เครื่องหน่วง
--------------------------------------------------
local function rainbowColor(sat, val, offset)
    local speed = Options.RainbowSpeed and Options.RainbowSpeed.Value or 5
    return Color3.fromHSV(((os.clock() * speed * 0.05) + (offset or 0)) % 1, sat, val)
end

function applyUIColors()
    for i, def in ipairs(UI_COLOR_DEFS) do
        local rb = Toggles["UIRainbow_" .. def.key]
        if rb and rb.Value then
            Library[def.prop] = rainbowColor(def.sat, def.val, (i - 1) * 0.12)
        else
            Library[def.prop] = Options["UIColor_" .. def.key].Value
        end
    end
    pcall(function()
        Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
    end)
    Library:UpdateColorsUsingRegistry()
end

for _, def in ipairs(UI_COLOR_DEFS) do
    Options["UIColor_" .. def.key]:OnChanged(applyUIColors)
    Toggles["UIRainbow_" .. def.key]:OnChanged(applyUIColors)
end

local rainbowAcc = 0
connect(RunService.RenderStepped, function(dt)
    rainbowAcc += dt
    if rainbowAcc < 0.05 then return end
    rainbowAcc = 0
    for _, def in ipairs(UI_COLOR_DEFS) do
        if Toggles["UIRainbow_" .. def.key].Value then
            applyUIColors()
            return
        end
    end
end)

--------------------------------------------------
-- สีเคอร์เซอร์เมาส์ (สามเหลี่ยมตอนเปิดเมนู)
--  - ปกติแพตช์ซอร์ส Linoria ให้ใช้สีที่เราตั้ง ถ้าแพตช์ไม่ติด (ซอร์สเปลี่ยน) จะวาดเคอร์เซอร์เองแทน
--------------------------------------------------
do
    local ownCursor
    if not env.__DragonCursorPatched then
        pcall(function() Library.ShowCustomCursor = false end)
        ownCursor = Drawing.new("Triangle")
        ownCursor.Filled = true
        ownCursor.Thickness = 1
        ownCursor.Visible = false
        table.insert(cleanups, function() ownCursor:Remove() end)
    end

    connect(RunService.RenderStepped, function()
        local c
        if Toggles.CursorRainbow.Value then
            c = rainbowColor(1, 1, 0)
        else
            c = Options.CursorColor.Value
        end
        env.__DragonCursorValue = c

        if ownCursor then
            local show = Window.Holder and Window.Holder.Visible
            ownCursor.Visible = show and true or false
            if show then
                local m = UserInputService:GetMouseLocation()
                ownCursor.Color = c
                ownCursor.PointA = Vector2.new(m.X, m.Y)
                ownCursor.PointB = Vector2.new(m.X + 16, m.Y + 6)
                ownCursor.PointC = Vector2.new(m.X + 6, m.Y + 16)
            end
        end
    end)

    table.insert(cleanups, function() env.__DragonCursorValue = nil end)
end

--------------------------------------------------
-- แตะ 3 นิ้วพร้อมกัน 2 ครั้ง เพื่อเปิด/ปิดเมนู (มือถือ)
--   ต้องยกนิ้วให้เหลือน้อยกว่า 3 ก่อนแตะชุดที่สอง และแตะภายในเวลาที่กำหนด
--------------------------------------------------
-- ซ่อนหน้าต่างหลังสร้าง UI เสร็จ: สคริปต์ทำงานเบื้องหลัง แต่ไม่แสดงเมนูเอง
if Window.Holder then
    Window.Holder.Visible = false
end

local REQUIRED_FINGERS = 3
local REQUIRED_TAPS    = 2     -- แตะ 3 นิ้วพร้อมกัน 2 ครั้งเพื่อเปิด/ปิด
local TAP_GAP          = 1.5   -- แตะชุดที่ 2 ต้องตามมาภายใน 1.5 วินาที
local FINGER_WINDOW    = 0.35  -- 3 นิ้วต้องแตะลงมาภายในกี่วินาที (กันนิ้วที่ค้างจอยอยู่/นิ้วค้างเก่านับรวม)

local touches, armed = {}, true
local tapCount, lastTap = 0, 0

-- นับเฉพาะนิ้วที่เพิ่งแตะลงมาพร้อมกัน ไม่นับนิ้วที่ค้างอยู่ก่อน (เช่นนิ้วที่คุมจอยเดิน)
local function recentCount(now)
    local n = 0
    for input, t in pairs(touches) do
        if input.UserInputState == Enum.UserInputState.End
            or input.UserInputState == Enum.UserInputState.Cancel then
            touches[input] = nil
        elseif now - t <= FINGER_WINDOW then
            n += 1
        end
    end
    return n
end

connect(UserInputService.InputBegan, function(input)
    if input.UserInputType ~= Enum.UserInputType.Touch then return end
    local now = os.clock()
    touches[input] = now

    if armed and recentCount(now) >= REQUIRED_FINGERS then
        armed = false
        if now - lastTap > TAP_GAP then tapCount = 0 end
        lastTap = now
        tapCount += 1

        if tapCount >= REQUIRED_TAPS then
            tapCount = 0
            Library:Toggle()
        end
    end
end)

connect(UserInputService.InputEnded, function(input)
    if input.UserInputType ~= Enum.UserInputType.Touch then return end
    touches[input] = nil
    -- ยกนิ้วจนเหลือน้อยกว่า 3 แล้วถึงนับครั้งถัดไป
    local n = 0
    for _ in pairs(touches) do n += 1 end
    if n < REQUIRED_FINGERS then armed = true end
end)

--------------------------------------------------
-- เก็บกวาดตอนปิดสคริปต์
--------------------------------------------------
Library:OnUnload(function()
    for _, c in ipairs(connections) do c:Disconnect() end
    for _, f in ipairs(cleanups) do pcall(f) end
    pcall(function() if _G.__DragonOutfitStop then _G.__DragonOutfitStop() end end)
    _G.__DragonOutfitStop = nil
end)
