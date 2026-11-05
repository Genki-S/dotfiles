lua << EOF
  local expanded_file_panel_height = 10
  local actions = require("diffview.actions")
  local Diff1 = require("diffview.scene.layouts.diff_1").Diff1

  require("diffview").setup({
    use_icons = false,
    keymaps = {
      file_panel = {
        { "n", "<cr>", actions.focus_entry, { desc = "Open the diff and focus it" } },
      },
    },
    file_panel = {
      win_config = {
        position = "top",
        height = expanded_file_panel_height,
      },
      listing_style = "list",
    },
    hooks = {
      -- Diff mode is meaningless with a single window, and it makes Tagbar ignore the buffer
      diff_buf_win_enter = function(_, _, ctx)
        if ctx.layout_name == "diff1_plain" then
          vim.opt_local.diff = false
        end
      end,
      view_opened = function(view)
        if view.class:name() ~= "DiffView" then
          return
        end

        local refocus_panel = false
        local is_initial_open = true

        view.emitter:on("file_open_pre", function(_, entry)
          if (entry.status == "A" or entry.status == "?") and not entry.layout:instanceof(Diff1) then
            entry:convert_layout(Diff1)
          end
          refocus_panel = view.panel:is_focused()
        end)
        -- Switching layouts creates new windows, which steals focus from the panel
        view.emitter:on("file_open_post", function(_, entry)
          -- Show no file until one is selected in the panel
          if is_initial_open then
            is_initial_open = false
            entry.layout:detach_files()
            view.cur_layout:open_null()
            view.nulled = true
          end
          if refocus_panel and not view.panel:is_focused() then
            view.panel:focus()
          end
        end)

        local panel = view.panel

        panel:on_autocmd("WinEnter", {
          callback = function()
            vim.api.nvim_win_set_height(panel.winid, expanded_file_panel_height)
          end,
        })
        panel:on_autocmd("WinLeave", {
          callback = function()
            panel:highlight_cur_file()
            vim.api.nvim_win_set_height(panel.winid, 1)
          end,
        })
      end,
    },
  })
EOF
