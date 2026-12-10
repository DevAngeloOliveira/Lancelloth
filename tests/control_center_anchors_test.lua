-- Regression guard for direct sibling anchor dependency cycles in the center.
local f=assert(io.open("vBot/control_center.otui","rb"))
local src=f:read("*a");f:close()
local roots,stack={},{}
for line in src:gmatch("[^\r\n]+") do
  local indent,body=line:match("^(%s*)(.-)%s*$")
  if body and body~="" and body:sub(1,2)~="//" then
    local depth=#indent
    while #stack>0 and stack[#stack].depth>=depth do table.remove(stack) end
    local parent=stack[#stack]
    if body:match("^[%a_][%w_]*$") or body:match("^[%a_][%w_]*%s*<%s*[%w_]+$") then
      local node={depth=depth,id=body,children={},deps={}}
      local siblings=parent and parent.children or roots
      siblings[#siblings+1]=node
      stack[#stack+1]=node
    elseif parent then
      local id=body:match("^id:%s*(%S+)$")
      if id then parent.id=id end
      local ref=body:match("^anchors%.[%w]+:%s*([%w_]+)%.[%w]+$")
      if ref and ref~="parent" then parent.deps[#parent.deps+1]=ref end
    end
  end
end
local count=0
local function verify(parent)
  local byId,active,done={},{},{}
  for _,n in ipairs(parent.children) do byId[n.id]=n end
  local function visit(n)
    assert(not active[n],"Anchor cycle: "..parent.id.." / "..n.id)
    if done[n] then return end
    active[n]=true
    for _,ref in ipairs(n.deps) do
      if byId[ref] then visit(byId[ref]) end
    end
    active[n]=nil;done[n]=true;count=count+1
  end
  for _,n in ipairs(parent.children) do visit(n);verify(n) end
end
for _,root in ipairs(roots) do verify(root) end
assert(count>0)
print("PASS: control center sibling anchor graph ("..count.." nodes)")
