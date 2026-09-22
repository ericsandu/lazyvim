local function sync_copilot_token()
  local config_dir = vim.fn.expand("$XDG_CONFIG_HOME")
  if not (config_dir and vim.fn.isdirectory(config_dir) > 0) then
    config_dir = vim.fn.expand("~/.config")
  end

  local copilot_dir = config_dir .. "/github-copilot"
  local hosts_path = copilot_dir .. "/hosts.json"
  local auth_db_path = copilot_dir .. "/auth.db"

  local auth_stat = vim.uv.fs_stat(auth_db_path)
  if not auth_stat then
    return
  end

  local hosts_stat = vim.uv.fs_stat(hosts_path)
  local need_sync = false

  if not hosts_stat or hosts_stat.size == 0 then
    need_sync = true
  elseif auth_stat.mtime.sec > hosts_stat.mtime.sec then
    need_sync = true
  end

  if not need_sync then
    return
  end

  local user, token

  -- Method 1: sqlite3 CLI
  if vim.fn.executable("sqlite3") == 1 then
    local res = vim.system({
      "sqlite3",
      auth_db_path,
      "SELECT user_login, CAST(token_ciphertext AS TEXT) FROM oauth_tokens LIMIT 1;",
    }):wait()
    if res.code == 0 and res.stdout then
      user, token = res.stdout:match("^(.-)|(%S+)")
    end
  end

  -- Method 2: Python3 sqlite3 module fallback
  if not (user and token) and vim.fn.executable("python3") == 1 then
    local py_script = [=[
import sqlite3, sys
try:
    conn = sqlite3.connect(sys.argv[1])
    row = conn.execute("SELECT user_login, token_ciphertext FROM oauth_tokens LIMIT 1").fetchone()
    if row:
        token = row[1].decode("utf-8") if isinstance(row[1], bytes) else str(row[1])
        print(f"{row[0]}|{token}")
except Exception:
    pass
]=]
    local res = vim.system({ "python3", "-c", py_script, auth_db_path }):wait()
    if res.code == 0 and res.stdout then
      user, token = res.stdout:match("^(.-)|(%S+)")
    end
  end

  if user and token then
    vim.fn.mkdir(copilot_dir, "p")
    local data = vim.json.encode({
      ["github.com"] = {
        user = user,
        oauth_token = token,
      },
    })
    local f = io.open(hosts_path, "w")
    if f then
      f:write(data)
      f:close()
    end
  end
end

-- Run on file load
sync_copilot_token()

return {
  {
    "yetone/avante.nvim",
    build = vim.fn.has("win32") ~= 0
        and "powershell -ExecutionPolicy Bypass -File Build.ps1 -BuildFromSource false"
        or "bash ./build.sh",
    init = function()
      sync_copilot_token()
    end,
    opts = {
      provider = "copilot",
    },
  },
}
