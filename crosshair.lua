script_name("Crosshair")
script_author("Claude")
script_version("1.0")

-- Mira centrada: un punto blanco en pantalla (como las miras de PC).
-- SA-MP mobile / MonetLoader. Requiere: mimgui.
-- /mira -> menu de ajustes  |  /mr -> activar / desactivar

local ok_imgui, imgui = pcall(require, 'mimgui')
if not ok_imgui then
    function main()
        while not isSampAvailable() do wait(100) end
        sampAddChatMessage("{FF0000}[Mira] {FFFFFF}Falta la libreria mimgui.", -1)
    end
    return
end

-- ================= CONFIG (se guarda sola) =================
local ok_ini, inicfg = pcall(require, 'inicfg')
local CFG_FILE = 'Crosshair.ini'
local defaults = {
    main = {
        enabled    = true,
        onlyWeapon = true,   -- solo con arma de fuego en la mano
        cross      = false,  -- agrega lineas alrededor del punto (+)
        outline    = true,   -- borde negro para que se vea sobre cualquier fondo
        size       = 3,      -- radio del punto (px)
        posX       = 50.0,   -- % del ancho de pantalla
        posY       = 40.0,   -- % del alto de pantalla (en GTA SA el punto de impacto esta algo arriba del centro)
        alpha      = 100,    -- opacidad (%)
    }
}
local cfg = defaults
if ok_ini then
    local ok, loaded = pcall(inicfg.load, defaults, CFG_FILE)
    if ok and loaded then cfg = loaded end
    pcall(inicfg.save, cfg, CFG_FILE)
end
local function saveCfg() if ok_ini then pcall(inicfg.save, cfg, CFG_FILE) end end

-- ================= ESTADO =================
local menuOpen     = imgui.new.bool(false)
local uiEnabled    = imgui.new.bool(cfg.main.enabled)
local uiOnlyWeapon = imgui.new.bool(cfg.main.onlyWeapon)
local uiCross      = imgui.new.bool(cfg.main.cross)
local uiOutline    = imgui.new.bool(cfg.main.outline)
local uiSize       = imgui.new.int(cfg.main.size)
local uiPosX       = imgui.new.float(cfg.main.posX)
local uiPosY       = imgui.new.float(cfg.main.posY)
local uiAlpha      = imgui.new.int(cfg.main.alpha)

local errMsg, shownErr = nil, nil

local function gamePaused()
    return type(isGamePaused) == 'function' and isGamePaused() or false
end

-- Arma de fuego en la mano (pistolas, escopetas, subfusiles, rifles, lanzadores)
local function hasGun()
    local ok, w = pcall(getCurrentCharWeapon, PLAYER_PED)
    return ok and w and w >= 22 and w <= 38
end

-- ================= DIBUJO =================
local function color(r, g, b)
    local a = math.floor(255 * cfg.main.alpha / 100)
    return bit.bor(bit.lshift(a, 24), bit.lshift(b, 16), bit.lshift(g, 8), r)
end

local function drawAll()
    if cfg.main.onlyWeapon and not hasGun() then return end

    local io = imgui.GetIO()
    local W, H = io.DisplaySize.x, io.DisplaySize.y
    local cx = math.floor(W * cfg.main.posX / 100)
    local cy = math.floor(H * cfg.main.posY / 100)
    local r = cfg.main.size
    local dl = imgui.GetWindowDrawList()
    local white, black = color(255, 255, 255), color(0, 0, 0)

    if cfg.main.cross then
        local gap, len = r + 4, r + 10
        local function bar(x1, y1, x2, y2)
            if cfg.main.outline then
                dl:AddLine(imgui.ImVec2(x1, y1), imgui.ImVec2(x2, y2), black, 4)
            end
            dl:AddLine(imgui.ImVec2(x1, y1), imgui.ImVec2(x2, y2), white, 2)
        end
        bar(cx - gap - len, cy, cx - gap, cy)
        bar(cx + gap, cy, cx + gap + len, cy)
        bar(cx, cy - gap - len, cx, cy - gap)
        bar(cx, cy + gap, cx, cy + gap + len)
    end

    if cfg.main.outline then
        dl:AddCircleFilled(imgui.ImVec2(cx, cy), r + 1.5, black, 16)
    end
    dl:AddCircleFilled(imgui.ImVec2(cx, cy), r, white, 16)
end

local function flag(name) return imgui.WindowFlags[name] or 0 end
local overlayFlags = bit.bor(
    flag('NoTitleBar'), flag('NoResize'), flag('NoMove'), flag('NoScrollbar'),
    flag('NoBackground'), flag('NoInputs'), flag('NoSavedSettings'),
    flag('NoFocusOnAppearing'), flag('NoBringToFrontOnFocus')
)

-- Ventana transparente a pantalla completa (no bloquea los toques)
imgui.OnFrame(
    function() return (cfg.main.enabled or menuOpen[0]) and isSampAvailable() and not gamePaused() end,
    function(player)
        -- con el menu abierto, el overlay no debe ocultar el cursor/toques
        player.HideCursor = not menuOpen[0]
        local io = imgui.GetIO()
        imgui.SetNextWindowPos(imgui.ImVec2(0, 0))
        imgui.SetNextWindowSize(io.DisplaySize)
        imgui.Begin("##crosshair_overlay", nil, overlayFlags)
        if cfg.main.enabled or menuOpen[0] then
            local ok, e = pcall(drawAll)
            if not ok then errMsg = tostring(e) end
        end
        imgui.End()
    end
)

-- ================= MENU =================
imgui.OnFrame(
    function() return menuOpen[0] end,
    function(player)
        player.HideCursor = false
        local io = imgui.GetIO()
        imgui.SetNextWindowPos(imgui.ImVec2(io.DisplaySize.x / 2, io.DisplaySize.y / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(460, 0), imgui.Cond.FirstUseEver)

        if imgui.Begin("Mira - Ajustes", menuOpen, imgui.WindowFlags.AlwaysAutoResize) then
            if imgui.Checkbox("Activada", uiEnabled)                          then cfg.main.enabled    = uiEnabled[0]    end
            if imgui.Checkbox("Solo con arma de fuego", uiOnlyWeapon)         then cfg.main.onlyWeapon = uiOnlyWeapon[0] end
            if imgui.Checkbox("Agregar cruz (+)", uiCross)                    then cfg.main.cross      = uiCross[0]      end
            if imgui.Checkbox("Borde negro", uiOutline)                       then cfg.main.outline    = uiOutline[0]    end
            imgui.Spacing()
            if imgui.SliderInt("Tamano", uiSize, 1, 12)                       then cfg.main.size  = uiSize[0]  end
            if imgui.SliderFloat("Posicion X (%)", uiPosX, 30, 70, "%.1f")    then cfg.main.posX  = uiPosX[0]  end
            if imgui.SliderFloat("Posicion Y (%)", uiPosY, 25, 70, "%.1f")    then cfg.main.posY  = uiPosY[0]  end
            if imgui.SliderInt("Opacidad (%)", uiAlpha, 20, 100)              then cfg.main.alpha = uiAlpha[0] end
            imgui.Spacing()
            if imgui.Button("Guardar y cerrar", imgui.ImVec2(-1, 50)) then
                saveCfg()
                menuOpen[0] = false
            end
        end
        imgui.End()
    end
)

-- ================= MAIN =================
function main()
    while not isSampAvailable() do wait(100) end

    sampRegisterChatCommand("mira", function() menuOpen[0] = not menuOpen[0] end)
    sampRegisterChatCommand("mr", function()
        cfg.main.enabled = not cfg.main.enabled
        uiEnabled[0] = cfg.main.enabled
        saveCfg()
        sampAddChatMessage("{00FF00}[Mira] {FFFFFF}" .. (cfg.main.enabled and "Activada" or "Desactivada"), -1)
    end)

    sampAddChatMessage("{00FF00}[Mira] {FFFFFF}Cargada. {FFFF00}/mira{FFFFFF} ajustes, {FFFF00}/mr{FFFFFF} on/off.", -1)

    while true do
        wait(500)
        if errMsg and errMsg ~= shownErr then
            shownErr = errMsg
            print("[Crosshair] ERROR: " .. errMsg)
            sampAddChatMessage("{FF0000}[Mira] Error: {FFFFFF}" .. errMsg:sub(1, 110), -1)
        end
    end
end

function onScriptTerminate(scr, quitGame)
    if scr == thisScript() then saveCfg() end
end
