local bo     = vim.bo
local fn     = vim.fn
bo.tabstop     = 4
bo.shiftwidth  = 4
bo.softtabstop = 4
bo.expandtab   = true

-- Return the Java debug and test extension JARs used by JDT LS.
-- `extension_dir` is the VS Code extension directory; non-bundle helper JARs
-- and the duplicate ASM bundle are excluded from the returned list.
local function get_bundles(extension_dir)
  local bundles      = fn.glob(extension_dir .. "/vscjava.vscode-java-debug/server/com.microsoft.java.debug.plugin-*.jar", true, true)
  local test_bundles = fn.glob(extension_dir .. "/vscjava.vscode-java-test/server/*.jar", true, true)
  for _, bundle in ipairs(test_bundles) do
    local name = fn.fnamemodify(bundle, ":t")
    if name ~= "com.microsoft.java.test.runner-jar-with-dependencies.jar"
      and name ~= "jacocoagent.jar"
      -- Temporary until JDT LS includes the fix for duplicate ASM 9.10.1 bundles (eclipse-jdtls/eclipse.jdt.ls#4005).
      and name ~= "org.objectweb.asm_9.10.1.jar" then
      table.insert(bundles, bundle)
    end
  end
  return bundles
end

-- When JDT LS or a Java extension changes, or the last initialization did not finish,
-- copy config and add -clean to cmd so the server rebuilds its bundle cache.
-- Mark the new bundle set ready only after the Java test command is available.
local function with_clean(config, extension_dir)
  local state_dir  = fn.stdpath("state") .. "/jdtls"
  local state_file = state_dir .. "/bundles"
  local identity   = fn.sha256(table.concat(
    { vim.uv.fs_realpath(fn.exepath "jdtls") or ""
    , vim.uv.fs_realpath(extension_dir .. "/vscjava.vscode-java-debug") or ""
    , vim.uv.fs_realpath(extension_dir .. "/vscjava.vscode-java-test") or ""
    }, "\n"))
  local state = fn.filereadable(state_file) == 1 and fn.readfile(state_file) or {}
  if state[1] == identity and state[2] == "ready" then
    return config
  end

  fn.mkdir(state_dir, "p")
  fn.writefile({ identity, "pending" }, state_file)
  local cleaned = vim.deepcopy(config)
  table.insert(cleaned.cmd, "-clean")
  cleaned.on_init = function (client)
    local provider = client.server_capabilities.executeCommandProvider or {}
    local commands = provider.commands or {}
    if vim.tbl_contains(commands, "vscode.java.test.findTestTypesAndMethods") then
      fn.writefile({ identity, "ready" }, state_file)
    end
  end
  return cleaned
end

-- An unnamed buffer has the invalid file:// URI, even when its directory has a project root.
if vim.api.nvim_buf_get_name(0) == "" then
  return
end

local root_dir = vim.fs.root(0, { ".git", "pom.xml" })
if not root_dir then
  return
end
local extension_dir = fn.expand "~/.nix-profile/share/vscode/extensions"
local config =
{ cmd =
  { "jdtls"
  , "-data"
  , fn.stdpath("data") .. "/jdtls/" .. fn.sha256(root_dir):sub(1, 16)
  }
, root_dir = root_dir
, init_options = { bundles = get_bundles(extension_dir) }
-- Bundles are set at startup; JDT LS has no additional bundles to reload.
, commands = { ["_java.reloadBundles.command"] = function () return {} end }
}

local jdtls = require "jdtls"

jdtls.start_or_attach(with_clean(config, extension_dir))

vim.keymap.set("n", "<leader>df", jdtls.test_class, { buffer = true })
vim.keymap.set("n", "<leader>dn", jdtls.test_nearest_method, { buffer = true })
