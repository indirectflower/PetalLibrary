-- [ made by harry femboy ]

local SETTINGS_PATH = "Petal/settings.json"
local memorySettings

local function readSettings()
    local raw
    if typeof(readfile) == "function" and typeof(isfile) == "function" then
        if isfile(SETTINGS_PATH) then raw = readfile(SETTINGS_PATH) end
    else
        raw = memorySettings
    end
    if not raw then return {} end
    local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
    return (ok and type(data) == "table") and data or {}
end

local function writeSettings(data)
    local raw = HttpService:JSONEncode(data)
    if typeof(writefile) == "function" then
        if typeof(isfolder) == "function" and not isfolder("Petal") then makefolder("Petal") end
        pcall(writefile, SETTINGS_PATH, raw)
    else
        memorySettings = raw
    end
end

local function keyFromName(name)
    if type(name) ~= "string" then return nil end
    local ok, key = pcall(function()
        if string.find(name, "MouseButton", 1, true) then return Enum.UserInputType[name] end
        return Enum.KeyCode[name]
    end)
    return ok and key or nil
end

function Window:BuildSettings(tab)
    local saved = readSettings()
    if saved.SilentLoad ~= nil then self.SilentLoad = saved.SilentLoad == true end

    local autoName = readAutoload()
    local autoOn = autoName ~= nil
    local autoConfig = autoName

    local ui = {}
    local loading = false
    local saveToken = 0

    local function saveSettings()
        local base = themes[self.ThemeName]
        local colors = {}
        if base then
            for _, entry in themeColorList do
                local key = entry[2]
                if copy[key] ~= base[key] then colors[key] = copy[key]:ToHex() end
            end
        end
        writeSettings({
            Theme = self.ThemeName, Colors = colors, Casing = casing,
            Font = ui.font and ui.font.Value or "Inter",
            Weight = ui.weight and ui.weight.Value or defaultWeight.Name,
            MenuKey = self.MenuKey and self.MenuKey.Name or false,
            Watermark = self.Watermark.Visible, HotkeyList = self.Hotkeys.Visible,
            SilentLoad = self.SilentLoad == true,
            AutoSaveConfig = ui.autosave ~= nil and ui.autosave.Value == true,
        })
    end
    self.SaveSettings = saveSettings

    local function scheduleSave()
        if loading then return end
        saveToken += 1
        local mine = saveToken
        task.delay(0.4, function()
            if mine == saveToken and self.Screen.Parent then saveSettings() end
        end)
    end

    local profiles = tab:Section({ Name = "Profiles", Icon = "cube", Side = 1 })
    profiles:Label({ Name = "Configs" })

    local selected
    local listbox = profiles:Listbox({
        Height = 177, Empty = "No configs yet", Options = self:ListConfigs(),
        Callback = function(v) selected = v end,
    })
    local nameBox = profiles:Textbox({ Placeholder = "Config name", NoSave = true })
    local configDropdown

    local function refreshLists()
        local list = self:ListConfigs()
        listbox:SetOptions(list)
        configDropdown:SetOptions(list)
    end

    profiles:Button({ Name = "Create", Callback = function()
        local text = nameBox.Instance.Text
        if text == "" then
            self:Notify({ Text = "Enter a config name first." })
            return
        end
        self:SaveConfig(text)
        refreshLists()
        self:Notify(('Created "%s".'):format(text))
    end })

    profiles:Button({ Name = "Load", Callback = function()
        if selected and self:LoadConfig(selected) then
            self:Notify(('Loaded "%s".'):format(selected))
        end
    end })

    profiles:Button({ Name = "Delete", Callback = function()
        if selected then
            self:DeleteConfig(selected)
            self:Notify(('Deleted "%s".'):format(selected))
            selected = nil
            refreshLists()
        end
    end })

    profiles:Button({ Name = "Overwrite", Callback = function()
        if selected then
            self:SaveConfig(selected)
            self:Notify(('Overwrote "%s".'):format(selected))
        end
    end })

    local function saveAutoload()
        writeAutoload(autoOn and autoConfig or nil)
    end

    local autoload = tab:Section({ Name = "Autoload", Icon = "cube", Side = 1 })
    autoload:Toggle({
        Name = "Load on start", Default = autoOn, NoSave = true,
        Callback = function(v) autoOn = v; saveAutoload() end,
    })
    configDropdown = autoload:Dropdown({
        Name = "Config", Options = self:ListConfigs(), Default = autoName, Empty = "No configs yet",
        NoSave = true, Callback = function(v) autoConfig = v; saveAutoload() end,
    })
    ui.silent = autoload:Toggle({
        Name = "Silent Load (start hidden)", Default = self.SilentLoad == true, NoSave = true,
        Callback = function(v) self.SilentLoad = v; scheduleSave() end,
    })
    ui.autosave = autoload:Toggle({
        Name = "Autosave Config", Default = saved.AutoSaveConfig == true, NoSave = true,
        Callback = function() scheduleSave() end,
    })

    local theming = tab:Section({ Name = "Theming", Icon = "cube", Side = 2 })
    ui.theme = theming:Dropdown({
        Name = "Theme", Options = themeOrder, Default = self.ThemeName, MaxRows = 11, NoSave = true,
        Callback = function(v) self:ApplyTheme(v); scheduleSave() end,
    })
    ui.casing = theming:Dropdown({
        Name = "Casing", Options = casingOptions, Default = casing, NoSave = true,
        Callback = function(v) self:SetCasing(v); scheduleSave() end,
    })
    theming:Divider()
    for _, entry in themeColorList do
        local key = entry[2]
        local picker = theming:Colorpicker({
            Name = entry[1], Default = copy[key], NoSave = true,
            Callback = function(c) self:SetThemeColor(key, c); scheduleSave() end,
        })
        table.insert(self.ThemeRows, { Key = key, Color = picker })
    end

    local menu = tab:Section({ Name = "Menu", Icon = "cube", Side = 2 })
    ui.menuKey = menu:Keybind({ Name = "Menu Key", Default = self.MenuKey, NoSave = true })
    function ui.menuKey.OnKeyChanged()
        self.MenuKey = ui.menuKey.Key
        if not ui.menuKey.Listening then scheduleSave() end
    end
    ui.watermark = menu:Toggle({
        Name = "Watermark", Default = true, NoSave = true,
        Callback = function(v) self.Watermark.Visible = v; scheduleSave() end,
    })
    ui.hotkeys = menu:Toggle({
        Name = "Hotkey List", Default = true, NoSave = true,
        Callback = function(v) self.Hotkeys.Visible = v; scheduleSave() end,
    })
    ui.font = menu:Dropdown({
        Name = "Font", Options = fontOptions, Default = "Inter", NoSave = true,
        Callback = function(v) self:SetFont(v); scheduleSave() end,
    })
    ui.weight = menu:Dropdown({
        Name = "Text Weight", Options = weightOptions, Default = defaultWeight.Name, NoSave = true,
        Callback = function(v) self:SetTextWeight(v); scheduleSave() end,
    })

    local function applySaved()
        loading = true
        if self.SilentLoad then self.Notify = function() end end -- no popups while restoring (class method is shadowed)

        local ok, err = pcall(function()
            if saved.Theme and themes[saved.Theme] and saved.Theme ~= self.ThemeName then
                self:ApplyTheme(saved.Theme, true)
            end
            ui.theme:Set(self.ThemeName, true)

            if type(saved.Colors) == "table" then
                for key, hex in saved.Colors do
                    if copy[key] ~= nil then
                        local good, color = pcall(Color3.fromHex, hex)
                        if good then self:SetThemeColor(key, color) end
                    end
                end
                for _, row in self.ThemeRows do row.Color:Set(copy[row.Key], nil, true) end
            end

            if saved.Casing and table.find(casingOptions, saved.Casing) then
                self:SetCasing(saved.Casing, true)
                ui.casing:Set(saved.Casing, true)
            end
            if saved.Font and fonts[saved.Font] then
                self:SetFont(saved.Font)
                ui.font:Set(saved.Font, true)
            end
            if saved.Weight and table.find(weightOptions, saved.Weight) then
                self:SetTextWeight(saved.Weight)
                ui.weight:Set(saved.Weight, true)
            end
            if saved.MenuKey then
                local key = keyFromName(saved.MenuKey)
                if key then ui.menuKey:Set(key) end
            end
            if saved.Watermark ~= nil then
                self.Watermark.Visible = saved.Watermark == true
                ui.watermark:Set(saved.Watermark == true, true)
            end
            if saved.HotkeyList ~= nil then
                self.Hotkeys.Visible = saved.HotkeyList == true
                ui.hotkeys:Set(saved.HotkeyList == true, true)
            end
        end)

        self.Notify = nil
        loading = false
        if not ok then warn("[Petal] could not restore saved settings: " .. tostring(err)) end
    end

    task.defer(function()
        applySaved()
        if autoName then
            local ok, loaded = pcall(self.LoadConfig, self, autoName)
            if ok and loaded and not self.SilentLoad then
                self:Notify(('Autoloaded "%s".'):format(autoName))
            end
        end
    end)

    task.spawn(function()
        local last
        while self.Screen and self.Screen.Parent do
            task.wait(1.5)
            if not loading and ui.autosave.Value and autoConfig then
                local ok, data = pcall(function() return self:_serialize() end)
                if ok and data ~= last then
                    if last ~= nil then self:SaveConfig(autoConfig) end
                    last = data
                end
            end
        end
    end)
end
