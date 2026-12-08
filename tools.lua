-- tools tab
setDefaultTab("HP")

-- User-authored local scripts are trusted code, not a sandbox.
-- Reject bytecode and compile before replacing the previous saved text.
local function compileLocalScript(text)
  if type(text) ~= "string" then return nil, "script must be text" end
  if text:sub(1, 1) == string.char(27) then return nil, "binary chunks are not accepted" end
  local compiler = loadstring or load
  if not compiler then return nil, "Lua compiler unavailable" end
  return compiler(text, "ingame_editor")
end

local function saveLocalScript(key, text)
  local fn, err = compileLocalScript(text)
  if not fn then
    warn("Script local invalido; original preservado: " .. tostring(err))
    return false
  end
  storage[key] = text
  reload()
  return true
end

-- allows to test/edit bot lua scripts ingame, you can have multiple scripts like this, just change storage.ingame_lua
UI.Button("--{Macros}--", function(newText)
  UI.MultilineEditorWindow(storage.ingame_macros or "", {title="DBO ORIGINS", description="You can add your custom macros (or any other lua code) here"}, function(text)
    saveLocalScript("ingame_macros", text)
  end)
end)
UI.Button("--{Hotkey}--", function(newText)
  UI.MultilineEditorWindow(storage.ingame_hotkeys or "", {title="DBO ORIGINS", description="You can add your custom hotkeys/singlehotkeys here"}, function(text)
    saveLocalScript("ingame_hotkeys", text)
  end)
end)

UI.Separator()

-- Iterate keys instead of an array of possibly nil script values.
for _, key in ipairs({"ingame_macros", "ingame_hotkeys"}) do
  local script = storage[key]
  if type(script) == "string" and script:match("%S") then
    local fn, err = compileLocalScript(script)
    if not fn then
      warn("Ingame script " .. key .. ": " .. tostring(err))
    else
      local status, result = pcall(fn)
      if not status then
        warn("Ingame script " .. key .. ": " .. tostring(result))
      end
    end
  end
end
