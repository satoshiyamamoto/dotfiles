-- shortcut: pin jdtls to the 1.64.0 milestone because the upstream mason-registry entry for v1.64.0
-- points to a non-existent snapshot (404: it reuses the 1.63.0 snapshot timestamp). Remove this module
-- and the `lua:mason-overrides` registry once mason-registry ships a valid jdtls download URL.
local VERSION = "v1.64.0"
local TARBALL_URL = "https://download.eclipse.org/jdtls/milestones/1.64.0/jdt-language-server-1.64.0-202612071418.tar.gz"

local registry_json = vim.fn.stdpath("data") .. "/mason/registries/github/mason-org/mason-registry/registry.json"
local lines = vim.fn.readfile(registry_json)
for _, spec in ipairs(vim.json.decode(table.concat(lines, "\n"))) do
  if spec.name == "jdtls" then
    spec.source.id = spec.source.id:gsub("@.*$", "@" .. VERSION)
    for _, download in ipairs(spec.source.download) do
      download.files["jdtls.tar.gz"] = TARBALL_URL
    end
    return spec
  end
end
error("jdtls not found in mason-registry")
