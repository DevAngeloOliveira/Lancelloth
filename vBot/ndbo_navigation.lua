-- Ported helpers from custom ndbo: scripts/home.lua, scripts/user.lua, 2travelui.lua.
local M={}
local function trim(s) return s:match("^%s*(.-)%s*$") end
function M.ids(s)
  local out={}
  for v in s:gmatch("[^,;]+") do
    local n=tonumber(trim(v))
    if n and n>=100 and n<=65535 and n%1==0 then out[n]=true end
  end
  return out
end
function M.names(s)
  local out={}
  for v in s:gmatch("[^,;]+") do
    v=trim(v):lower()
    if v~="" then out[v]=true end
  end
  return out
end
function M.distance(a,b)
  if not a or not b or a.z~=b.z then return nil end
  return math.max(math.abs(a.x-b.x),math.abs(a.y-b.y))
end
-- Original effect scan, with nil guard.
function M.hasEffect(tile, effect)
    if not tile then return false end
    for _, fx in ipairs(tile:getEffects()) do
      if fx:getId() == effect then
        return true
      end
    end
    return false
end
-- Original travel message markers.
local travelMessageMarkers = {
    "Olá! Eu posso te levar para",
    "Eu posso te levar para",
    "Posso te levar para",
    "Eu posso lhe levar para",
    "Posso lhe levar para",
    "Eu posso te teleportar para",
    "Posso te teleportar para",
    "Eu posso te transportar para",
    "Posso te transportar para",
    "I can take you to",
    "I can teleport you to",
    "Digite o nome do local que deseja se teletransportar:",
    "Digite o nome do local que deseja se teleportar:",
    "Digite o local que deseja se teletransportar:",
    "Digite o local que deseja se teleportar:",
    "Os seguintes locais:",
    "Os seguintes destinos:",
    "Seguintes locais:",
    "Seguintes destinos:",
    "Locais disponíveis:",
    "Destinos disponíveis:",
    "The following locations:",
    "The following destinations:",
    "Available destinations:",
    "Choose your destination:"
}
function M.destinations(text)
    if type(text)~="string" or #text>4096 then return {} end
    local lowerText = text:lower()
    local bestMarkerEndPosition = nil
    for _, marker in ipairs(travelMessageMarkers) do
        local lowerMarker = marker:lower()
        local startPosition, endPosition = lowerText:find(lowerMarker, 1, true)
        if startPosition and (not bestMarkerEndPosition or endPosition > bestMarkerEndPosition) then
            bestMarkerEndPosition = endPosition
        end
    end
    if not bestMarkerEndPosition then return {} end
    local cityText=trim(text:sub(bestMarkerEndPosition+1)):gsub("^:%s*",""):gsub("[.!?]%s*$","")
    cityText=cityText:gsub(";",",")
    local cities,seen={},{}
    for cityName in cityText:gmatch("[^,]+") do
        cityName=trim(trim(cityName):gsub("^[%[%{]+",""):gsub("[%]%}]+$",""))
        if #cityName>0 and #cityName<=80 and not cityName:find("[%c{}:!?]") and not seen[cityName:lower()] then
          cities[#cities+1]=cityName;seen[cityName:lower()]=true
        end
        if #cities>=40 then break end
    end
    return cities
end
-- Original distance labels, replacing the client-only trim method.
M.senseDistance = function(text, rangeText)
  local message = (text or ""):lower()
  local range = trim((rangeText or ""):lower())
  if message:find("standing next to you", 1, true) or
    message:find("next to you", 1, true) then
    return "AO LADO"
  elseif message:find("very far", 1, true) or range:find("very far", 1, true) then
    return "MUITO LONGE"
  elseif message:find("far", 1, true) or range:find("far", 1, true) then
    return "LONGE"
  elseif message:find("above you", 1, true) or
    message:find("higher level", 1, true) then
    return "ACIMA"
  elseif message:find("below you", 1, true) or
    message:find("lower level", 1, true) then
    return "ABAIXO"
  elseif message:find("near", 1, true) or
    message:find("close", 1, true) then
    return "PERTO"
  elseif message:find("to the", 1, true) then
    return "PERTO"
  end
  return "FORA DA TELA"
end
Lancelloth=Lancelloth or {}
Lancelloth.ndboNavigation=M
return M
