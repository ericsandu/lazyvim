-- Use Hermes (via ACP) as the avante backend instead of an API provider.

-- Run `fn(sidebar)` once the agent session is up. Avante's own pickers give up after 10s,
-- which is about how long `hermes acp` takes to start.
local function with_session(fn)
  local avante = require("avante")
  local sidebar = avante.get(false)
  local opening = not (sidebar and sidebar:is_open())
  if opening then
    avante.open_sidebar({ ask = false }) -- opening an ACP sidebar connects by itself
    sidebar = avante.get(false)
  end
  if not sidebar then
    return
  end

  local function ready()
    local client = sidebar.acp_client
    return client
      and client:is_ready()
      and client.config_options
      and sidebar.chat_history
      and sidebar.chat_history.acp_session_id
  end
  if ready() then
    return fn(sidebar)
  end

  local client = sidebar.acp_client
  if not opening and (not client or client.connection_state ~= "connecting") then
    sidebar:handle_submit("")
  end
  vim.notify("Waiting for Hermes to start...")
  local attempts = 0
  local function poll()
    attempts = attempts + 1
    if ready() then
      fn(sidebar)
    elseif attempts < 300 then
      vim.defer_fn(poll, 200)
    else
      vim.notify("Hermes did not start within 60s; try :AvanteRestart", vim.log.levels.WARN)
    end
  end
  vim.defer_fn(poll, 200)
end

local function pick(category, prompt)
  with_session(function()
    require("avante.acp_config_selector").open(category, prompt)
  end)
end

local function pick_model()
  if require("avante.api").is_acp_provider() then
    pick("model", "Hermes model> ")
  else
    vim.cmd("AvanteModels")
  end
end

-- With `effort` set it directly, otherwise open a picker.
local function reasoning(effort)
  if not effort or effort == "" then
    return pick("thought_level", "Reasoning effort> ")
  end
  with_session(function(sidebar)
    sidebar.acp_client:set_session_option(
      sidebar.chat_history.acp_session_id,
      "reasoning_effort",
      effort,
      vim.schedule_wrap(function(_, err)
        if err then
          vim.notify("Reasoning effort: " .. (err.message or "failed"), vim.log.levels.ERROR)
        else
          vim.notify("Reasoning effort: " .. effort)
        end
      end)
    )
  end)
end

-- Start a new agent process and reload the current session into it.
local function restart()
  local sidebar = require("avante").get(false)
  if sidebar and sidebar:is_open() then
    if sidebar.is_generating then
      require("avante.llm").cancel_inflight_request()
    end
    sidebar:stop_acp_client()
  end
  with_session(function()
    vim.notify("Hermes is running")
  end)
end

-- Hermes has no `session/delete`, so avante's /clear fails. Close the session instead.
local function patch_delete_session()
  local client = require("avante.libs.acp_client")
  local delete = client.delete_session
  client.delete_session = function(self, session_id, callback)
    delete(self, session_id, function(err)
      if err and err.message == "Method not found" then
        self:close_session(session_id, callback)
      elseif callback then
        callback(err)
      end
    end)
  end
end

return {
  {
    "yetone/avante.nvim",
    optional = true,
    init = function()
      vim.api.nvim_create_user_command("AvanteReasoning", function(cmd)
        require("lazy").load({ plugins = { "avante.nvim" } })
        reasoning(cmd.args)
      end, { nargs = "?", desc = "Set Hermes reasoning effort" })
      vim.api.nvim_create_user_command("AvanteRestart", function()
        require("lazy").load({ plugins = { "avante.nvim" } })
        restart()
      end, { desc = "Restart the ACP agent" })
    end,
    keys = {
      { "<leader>am", pick_model, desc = "Select Avante Model" },
      {
        "<leader>aR",
        function()
          reasoning()
        end,
        desc = "Avante Reasoning Effort",
      },
      { "<leader>aX", restart, desc = "Restart Avante Agent" },
    },
    opts = function(_, opts)
      patch_delete_session()
      opts.provider = "hermes"
      opts.acp_providers = vim.tbl_deep_extend("force", opts.acp_providers or {}, {
        hermes = { command = "hermes", args = { "acp" }, env = {}, reconnect = true },
      })
      opts.slash_commands = vim.list_extend(opts.slash_commands or {}, {
        {
          name = "model",
          description = "Select model",
          callback = function()
            pick_model()
          end,
        },
        {
          name = "reasoning",
          description = "Set reasoning effort: /reasoning [level]",
          callback = function(_, args)
            reasoning(args)
          end,
        },
      })
    end,
  },
}
