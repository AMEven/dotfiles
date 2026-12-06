local bo     = vim.bo
local fn     = vim.fn
bo.tabstop     = 4
bo.shiftwidth  = 4
bo.softtabstop = 4
bo.expandtab   = true

local root_dir = vim.fs.root(0, { ".git", "pom.xml" })
if not root_dir then
  return
end
local extension_dir = fn.expand "~/.nix-profile/share/vscode/extensions"
local bundles       = fn.glob(extension_dir .. "/vscjava.vscode-java-debug/server/com.microsoft.java.debug.plugin-*.jar", true, true)
local test_bundles  = fn.glob(extension_dir .. "/vscjava.vscode-java-test/server/*.jar", true, true)
for _, bundle in ipairs(test_bundles) do
  local name = fn.fnamemodify(bundle, ":t")
  if name ~= "com.microsoft.java.test.runner-jar-with-dependencies.jar"
    and name ~= "jacocoagent.jar"
    -- Temporary until JDT LS includes the fix for duplicate ASM 9.10.1 bundles (eclipse-jdtls/eclipse.jdt.ls#4005).
    and name ~= "org.objectweb.asm_9.10.1.jar" then
    table.insert(bundles, bundle)
  end
end
local config =
{ cmd =
  { "jdtls"
  , "-data"
  , fn.stdpath("data") .. "/jdtls/" .. fn.sha256(root_dir):sub(1, 16)
  }
, root_dir = root_dir
, init_options = { bundles = bundles }
}

local jdtls = require "jdtls"

jdtls.start_or_attach(config)

vim.keymap.set("n", "<leader>df", jdtls.test_class, { buffer = true })
vim.keymap.set("n", "<leader>dn", jdtls.test_nearest_method, { buffer = true })
