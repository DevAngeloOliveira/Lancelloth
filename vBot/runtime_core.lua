-- Runtime v2 foundation. Pure Lua 5.1-compatible; no native hooks or storage writes.
local M={}
local function finite(v) return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge end
local function name(v) return type(v)=="string" and v:match("%S")~=nil end
local function report(fn,id,err) if fn then pcall(fn,id,tostring(err)) end end
function M.newEventBus(opts)
  opts=opts or {}
  local limit=opts.maxDepth or 8
  assert(finite(limit) and limit>=1 and limit%1==0,"invalid depth")
  local topics,seq,depth,closed={},0,0,false
  local bus={}
  function bus.on(event,owner,fn,priority)
    if closed or not name(event) or not name(owner) or type(fn)~="function" or not finite(priority or 0) then return nil,"invalid listener" end
    seq=seq+1
    local entry={event=event,owner=owner,fn=fn,priority=priority or 0,id=seq,active=true}
    local list=topics[event] or {};topics[event]=list;list[#list+1]=entry
    table.sort(list,function(a,b) if a.priority==b.priority then return a.id<b.id end return a.priority>b.priority end)
    return entry.id
  end
  function bus.off(token)
    for event,list in pairs(topics) do
      for i,e in ipairs(list) do
        if e.id==token then
          e.active=false;table.remove(list,i)
          if #list==0 then topics[event]=nil end
          return true
        end
      end
    end
    return false
  end
  function bus.offOwner(owner)
    local ids={}
    for _,list in pairs(topics) do for _,e in ipairs(list) do if e.owner==owner then ids[#ids+1]=e.id end end end
    for _,id in ipairs(ids) do bus.off(id) end
    return #ids
  end
  function bus.emit(event,payload)
    if closed or depth>=limit then return nil,"closed or depth limit" end
    local snapshot={}
    for i,e in ipairs(topics[event] or {}) do snapshot[i]=e end
    depth=depth+1
    local delivered,failed=0,0
    for _,e in ipairs(snapshot) do
      if not closed and e.active then
        local ok,err=pcall(e.fn,payload)
        if ok then delivered=delivered+1 else failed=failed+1;report(opts.onError,e.owner,err) end
      end
    end
    depth=depth-1
    return delivered,failed
  end
  function bus.close()
    closed=true
    for _,list in pairs(topics) do for _,e in ipairs(list) do e.active=false end end
    topics={}
  end
  return bus
end
function M.newScheduler(opts)
  opts=opts or {}
  assert(type(opts.clock)=="function","clock required")
  local budget,cap,aging=opts.budgetMs or 10,opts.maxHandlers or 32,opts.agingMs or 1000
  assert(finite(budget) and budget>0 and finite(cap) and cap>=1 and cap%1==0 and finite(aging) and aging>0,"invalid scheduler limits")
  local jobs,seq,last,busy,closed={},0,nil,false,false
  local api={}
  local function read()
    local ok,v=pcall(opts.clock)
    if ok and finite(v) then return v end
  end
  local function rebase(t)
    for _,j in pairs(jobs) do j.due=t+j.interval end
    last=t
  end
  function api.register(id,cfg)
    if closed or not name(id) or type(cfg)~="table" or type(cfg.handler)~="function" or not finite(cfg.interval) or cfg.interval<=0 or not finite(cfg.priority or 0) then return false,"invalid task" end
    if jobs[id] then return false,"duplicate task" end
    local t=read();if not t then return false,"clock unavailable" end
    seq=seq+1
    jobs[id]={id=id,seq=seq,interval=cfg.interval,priority=cfg.priority or 0,fn=cfg.handler,due=t+cfg.interval,count=0,errors=0,lastMs=0,maxMs=0,maxLag=0,enabled=true}
    return true
  end
  function api.unregister(id) if not jobs[id] then return false end;jobs[id]=nil;return true end
  function api.reset()
    if closed or busy then return false end
    local t=read();if not t then return false end
    rebase(t);return true
  end
  function api.tick()
    if closed or busy then return nil,"closed or busy" end
    local start=read();if not start then return nil,"clock unavailable" end
    if last and start<last then rebase(start);return 0,"clock reset" end
    last=start;busy=true
    local ready={}
    for _,j in pairs(jobs) do if j.enabled and j.due<=start then ready[#ready+1]=j end end
    table.sort(ready,function(a,b)
      local pa=a.priority+math.floor((start-a.due)/aging)
      local pb=b.priority+math.floor((start-b.due)/aging)
      if pa~=pb then return pa>pb end
      if a.due~=b.due then return a.due<b.due end
      return a.seq<b.seq
    end)
    local count,reason=0,nil
    for _,j in ipairs(ready) do
      if closed or count>=cap then break end
      local t=read()
      if not t then reason="clock unavailable";break end
      if t<last then rebase(t);reason="clock reset";break end
      last=t
      if t-start>=budget then break end
      if jobs[j.id]==j and j.enabled then
        local lag=t-j.due
        j.due=t+j.interval;j.count=j.count+1;count=count+1
        j.maxLag=math.max(j.maxLag,lag)
        local ok,err=pcall(j.fn,t,lag)
        local finish=read()
        if finish and finish>=t then j.lastMs=finish-t;j.maxMs=math.max(j.maxMs,j.lastMs);last=finish end
        if not ok then j.errors=j.errors+1;j.enabled=false;report(opts.onError,j.id,err) end
        if not finish then reason="clock unavailable";break end
        if finish<t then rebase(finish);reason="clock reset";break end
      end
    end
    busy=false
    return count,reason
  end
  function api.snapshot()
    local out={}
    for id,j in pairs(jobs) do out[id]={enabled=j.enabled,count=j.count,errors=j.errors,lastMs=j.lastMs,maxMs=j.maxMs,maxLag=j.maxLag,due=j.due} end
    return out
  end
  function api.close() closed=true;jobs={} end
  return api
end
Lancelloth=Lancelloth or {}
Lancelloth.runtimeCore=M
return M
