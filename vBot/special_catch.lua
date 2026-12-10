-- Passive observation of two matching own spell echoes. No casts or live gates.
local M={}
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function clean(s)
  if type(s)~='string' or #s>160 or s:find('%c') then return nil end
  return s:match('^%s*(.-)%s*$'):lower()
end
function M.new()
  local api,capture={}
  function api.cancel() capture=nil end
  local function valid(scope,id,slot,t)
    return type(scope)=='string' and scope~='' and id~=nil and type(slot)=='number' and slot%1==0 and slot>=1 and slot<=10 and finite(t)
  end
  local function current(scope,id,slot,t)
    if not capture then return nil,'idle' end
    if not valid(scope,id,slot,t) or capture.scope~=scope or capture.id~=id or capture.slot~=slot or t<capture.last then
      capture=nil;return nil,'session_changed'
    end
    if t>capture.deadline then capture=nil;return nil,'expired' end
    capture.last=t;return capture
  end
  function api.start(scope,id,slot,t,spell,alias)
    local formula,echo=clean(spell),clean(alias or '')
    if not valid(scope,id,slot,t) or not formula or formula=='' or not echo then return false,'invalid_capture' end
    capture={scope=scope,id=id,slot=slot,last=t,deadline=t+120000,spell=formula,alias=echo,expected=echo~='' and echo or formula}
    return true
  end
  function api.observe(scope,id,slot,t,text)
    local c=current(scope,id,slot,t)
    if not c or c.interval or clean(text)~=c.expected then return false end
    if not c.first then c.first=t;return true end
    local dt=t-c.first
    if dt<150 then return false end
    c.interval=dt;return true
  end
  function api.read(scope,id,slot,t,spell,alias)
    local c,why=current(scope,id,slot,t)
    if not c then return nil,why end
    if clean(spell)~=c.spell or clean(alias or '')~=c.alias then return nil,'draft_changed' end
    if not c.interval then return nil,c.first and 'waiting_second' or 'waiting_first' end
    return c.interval,'observed'
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.specialCatch=M
return M
