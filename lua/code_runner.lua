vim.api.nvim_create_user_command("RunPython", function()
  local current_file = vim.fn.expand("%:p")
  if current_file == "" then
    vim.notify("No file open", vim.log.levels.ERROR)
    return
  end

  if vim.bo.filetype ~= "python" then
    vim.notify("Current buffer is not a python script", vim.log.levels.WARN)
  end

  vim.cmd("silent! write")

  local buf_name = "PythonRunnerTerminal"
  local target_buf = nil

  -- Find the buffer with the specified name
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_get_name(bufnr):match(buf_name .. "$") then
      target_buf = bufnr
      break
    end
  end

  local target_win = nil
  if target_buf then
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_buf(win) == target_buf then
        target_win = win
        break
      end
    end
  end

  if target_win and vim.api.nvim_win_is_valid(target_win) then
    vim.api.nvim_set_current_win(target_win)
  else
    vim.cmd("botright 10split")
    target_win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_height(target_win, 10)

    if target_buf and vim.api.nvim_buf_is_valid(target_buf) then
      vim.api.nvim_win_set_buf(target_win, target_buf)
    else
      target_buf = vim.api.nvim_create_buf(true, false)
      vim.api.nvim_buf_set_name(target_buf, buf_name)
      vim.api.nvim_win_set_buf(target_win, target_buf)
      -- vim.fn.termopen({ "python3", current_file })
      vim.fn.jobstart({ "python3", current_file}, { term=true } )
      vim.cmd("startinsert")

      -- Create local buffer keymap for "q" to close the terminal buffer, if it is both in normal or insert mode, send also Ctrl-c to the terminal to stop the running process
      vim.api.nvim_buf_set_keymap(target_buf, "n", "q", "<Cmd>lua vim.api.nvim_win_close(0, true)<CR>", { noremap = true, silent = true })

      return
    end
  end

  local chan = vim.api.nvim_get_option_value("channel", { buf = target_buf })
  if chan and chan > 0 then
    pcall(vim.fn.jobstop, chan)
  end

  -- Clear the terminal buffer before running the new command
  vim.bo[target_buf].modifiable = true
  vim.api.nvim_buf_set_lines(target_buf, 0, -1, false, {})
  vim.bo[target_buf].modifiable = false

  vim.fn.termopen({ "python3", current_file })
  vim.cmd("startinsert")
end, { nargs = 0 })

vim.keymap.set("n", "<leader>te", ":RunPython<CR>", { noremap = true, silent = true, desc = "Run Python script in terminal" })
