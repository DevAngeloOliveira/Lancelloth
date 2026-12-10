-- Silver Keep OTUI decoration. No engine or native widget override.
local M={}
local images={['/images/ui/panel_flat']=true,['/imagens/painel']=true,['/imagens/x_x2']=true,['/imagens/timespell']=true,['/imagens/scripts2']=true}
local assets={'panel.png','button.png','button_hover.png','button_pressed.png'}
local kinds={Button=true,MainWindow=true,FlatPanel=true,ScrollableFlatPanel=true}
local function indent(line) return #(line:match('^ *') or '') end
local function split(source)
  local result={}
  for line in (source..'\n'):gmatch('(.-)\n') do result[#result+1]=line end
  return result
end
local function skin(kind,path)
  if kind=='Button' then
    return {'image-source: '..path..'button.png','image-clip: 0 0 250 38','image-border: 3','image-color: #ffffff','$hover !disabled:','  image-source: '..path..'button_hover.png','  image-clip: 0 0 250 38','$pressed:','  image-source: '..path..'button_pressed.png','  image-clip: 0 0 250 38'}
  end
  local p={'image-source: '..path..'panel.png','image-clip: 0 0 128 80','image-border: '..(kind=='MainWindow' and '6' or '1'),'image-color: #ffffff'}
  if kind=='MainWindow' then p[#p+1]='image-border-top: 27' end
  return p
end
function M.transform(source,path)
  if type(source)~='string' or type(path)~='string' or not path:match('^/bot/[^/]+/vBot/silver_keep/$') then return source end
  local lines=split(source);local inserts={};local inCode
  for i,line in ipairs(lines) do
    local n=indent(line)
    if inCode and line:match('%S') and n<=inCode then inCode=nil end
    if not inCode and line:match('^%s*[@!]?[%w_-]+:%s*|%s*$') then inCode=n
    elseif not inCode then
      local kind=line:match('^ *[%a][%w_]*%s+<%s+([%a][%w_]*)%s*$') or line:match('^ *([%a][%w_]*)%s*$')
      if kinds[kind] then
        local j=i+1;local custom=false
        while j<=#lines and (not lines[j]:match('%S') or indent(lines[j])>n) do
          local child=lines[j]
          if indent(child)==n+2 and (child:match('^%s*image%-') or child:match('^%s*icon:') or child:match('^%s*icon%-source:') or (kind=='Button' and child:match('^%s*%$'))) then custom=true end
          j=j+1
        end
        if not custom then inserts[i]=skin(kind,path) end
      end
      local value=line:match('^%s*image%-source:%s*(%S+)%s*$')
      if images[value] then lines[i]=line:gsub('%S+%s*$',function() return path..'panel.png' end) end
      if line:match('^%s*background%-color:%s*#3d5a78%s*$') then lines[i]=line:gsub('#3d5a78','#483568') end
      local color=line:match('^%s*color:%s*(%S+)%s*$')
      if color=='pink' or color=='#b4b4b4' or color=='#aeaeae' then lines[i]=line:gsub('%S+%s*$',function() return '#c6cbd8' end) end
    end
  end
  local out={}
  for i,line in ipairs(lines) do
    out[#out+1]=line
    if inserts[i] then local p=string.rep(' ',indent(line)+2);for _,value in ipairs(inserts[i]) do out[#out+1]=p..value end end
  end
  return table.concat(out,'\n')
end
function M.assetPath(config)
  if type(config)~='string' or config=='' or config=='.' or config=='..' or config:find('[%c/\\]') then return nil end
  return '/bot/'..config..'/vBot/silver_keep/'
end
function M.layout(source)
  local ok,result=pcall(function()
    local config=modules.game_bot.contentsPanel.config:getCurrentOption().text
    local path=M.assetPath(config)
    if not path or not g_resources or type(g_resources.fileExists)~='function' then return source end
    for _,name in ipairs(assets) do if not g_resources.fileExists(path..name) then return source end end
    return M.transform(source,path)
  end)
  return ok and result or source
end
Lancelloth=Lancelloth or {};Lancelloth.silverTheme=M
return M
