-- Single session-local Auto Bless controller; no client dependencies.
local M={}
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
function M.new(send,notice)
  assert(type(send)=="function")
  local api,scope,identity,last,ready,zero,deadline,state={}
  local function reset()
    scope,identity,last,ready,zero,deadline,state=nil,nil,nil,nil,nil,nil,"idle"
  end
  reset()
  function api.tick(enabled,key,id,now,mask)
    if enabled~=true or not key or not id or not finite(now) then reset();return end
    if scope~=key or identity~=id or (last and now<last) then
      reset();scope,identity,ready,state=key,id,now+2000,"waiting"
    end
    last=now
    local known=finite(mask) and mask>=0 and mask%1==0
    if known and mask>0 then
      state="protected";zero=nil;deadline=nil;return
    end
    if state=="pending" then
      if now>=deadline then
        state="unconfirmed";deadline=nil
        if notice then pcall(notice,"Bless nao confirmada; verifique antes de tentar novamente.") end
      end
      return
    end
    if state=="unconfirmed" or state=="reported" then return end
    if not known or now<ready then zero=nil;return end
    if not zero then zero=now;return end
    if now-zero<500 then return end
    state="pending";deadline=now+3000;zero=nil
    local ok,result=pcall(send)
    if (not ok or result==false) and state=="pending" then
      state="unconfirmed";deadline=nil
      if notice then pcall(notice,"Falha no envio de !bless; verifique manualmente.") end
    end
  end
  function api.observe(key,id,now,text)
    if state~="pending" or scope~=key or identity~=id or not finite(now) or now<last or now>deadline or type(text)~="string" then return false end
    if text:match("^%s*(.-)%s*$"):lower()~="you already have all blessings." then return false end
    state="reported";deadline=nil;return true
  end
  function api.status() return state end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.autoBless=M
return M
