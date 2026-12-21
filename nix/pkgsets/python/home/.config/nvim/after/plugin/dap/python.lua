local dap = require "dap"

dap.adapters.debugpy =
{ type = "executable"
, command = "debugpy-adapter"
, options = { source_filetype = "python" }
}

dap.configurations.python =
{ { type = "debugpy"
  , name = "Launch file"
  , request = "launch"

  , console = "integratedTerminal"
  , program = "${file}"
  , pythonPath = function ()
      local cwd = vim.fn.getcwd()

      if vim.fn.executable(cwd .. "/.venv/bin/python") == 1 then
        return cwd .. "/.venv/bin/python"
      else
        return "python3"
      end
    end
  , args = function ()
      return coroutine.create(function (cb)
        vim.ui.input(
          { prompt = "Script Arguments"
          , scope  =  "buffer"
          }
        , function (argstr)
            local args = require "dap.utils".splitstr(argstr or "")
            coroutine.resume(cb, args)
          end
        )
      end)
    end
  }
}
