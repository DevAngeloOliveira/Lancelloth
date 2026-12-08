-- store_gresources.lua - backend do lancelloth_store sobre g_resources. F0.
-- Lua 5.1/LuaJIT. Usa so as funcoes que os scripts da origem ja usam
-- (achado A-2): fileExists, readFileContents, writeFileContents.
-- Recebe a tabela g_resources por parametro (nos testes, o stub offline).
-- Lacunas: se readFileContents lanca erro ou devolve nil em falha, e o que
-- writeFileContents devolve. Por isso tudo passa por pcall e o store confere
-- cada gravacao relendo o arquivo.
local M = {}

function M.backend(gr)
  assert(type(gr) == "table", "store_gresources: precisa da tabela g_resources")
  return {
    exists = function(path)
      local ok, r = pcall(gr.fileExists, path)
      if not ok then return nil, tostring(r) end
      if type(r) ~= "boolean" then return nil, "fileExists sem resultado booleano" end
      return r
    end,
    read = function(path)
      local ok, r = pcall(gr.readFileContents, path)
      if not ok then return nil, tostring(r) end
      if type(r) ~= "string" then return nil, "leitura sem texto" end
      return r
    end,
    write = function(path, data)
      local ok, r = pcall(gr.writeFileContents, path, data)
      if not ok then return nil, tostring(r) end
      return true -- informativo; o store nao confia nisto
    end,
  }
end

Lancelloth = Lancelloth or {}
Lancelloth.gresourcesBackend = M.backend
return M
