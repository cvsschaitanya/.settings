#!/usr/bin/env bash
# __#__~/.tmux/scripts/scrollback-nvim.sh__#__
# Usage: scrollback-nvim.sh <client_name> <pane_id>
# Opens a pane's scrollback in nvim inside a borderless popup laid directly
# over the pane, locked to the same top row so visible lines do not move.
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/bin:/bin:$PATH"
export LANG="en_US.UTF-8"
export LC_ALL="en_US.UTF-8"

client="$1"
pane="$2"

{
  IFS= read -r width
  IFS= read -r height
  IFS= read -r hist
  IFS= read -r in_mode
  IFS= read -r scroll_pos
  IFS= read -r cx
  IFS= read -r cy
  IFS= read -r copy_cx
  IFS= read -r copy_cy
  IFS= read -r pane_path
} < <(
  tmux display-message -p -t "$pane" \
    $'#{pane_width}\n#{pane_height}\n#{history_size}\n#{pane_in_mode}\n#{scroll_position}\n#{cursor_x}\n#{cursor_y}\n#{copy_cursor_x}\n#{copy_cursor_y}\n#{pane_current_path}'
)
[ -d "$pane_path" ] || pane_path="$HOME"

if [ "$in_mode" = "1" ]; then
  top_line=$(( hist + 1 - ${scroll_pos:-0} ))
  [ "$top_line" -ge 1 ] || top_line=1
  cur_line=$(( top_line + ${copy_cy:-0} ))
  cur_col=${copy_cx:-0}
else
  top_line=$(( hist + 1 ))
  cur_line=$(( top_line + ${cy:-0} ))
  cur_col=${cx:-0}
fi

tmp=$(mktemp "${TMPDIR:-/tmp}/tmux-scrollback.XXXXXX")
trap 'rm -f "$tmp"' EXIT

# Capture unjoined screen rows (-p without -J) so buffer line numbers match
# screen rows 1-to-1; strip trailing horizontal padding and trailing blank rows.
tmux capture-pane -p -t "$pane" -S - | awk '
  { sub(/[[:blank:]]+$/, ""); lines[NR] = $0; if ($0 != "") last = NR }
  END { for (i = 1; i <= last; i++) print lines[i] }
' > "$tmp"

if [ "$in_mode" = "1" ]; then
  tmux send-keys -t "$pane" -X cancel
fi

# Re-apply after VeryLazy because lualine and LazyVim options set laststatus=3,
# scrolloff=4, and sidescrolloff=8 asynchronously during startup.
lua_init=$(cat <<EOF
local function sync_view()
  local total = vim.api.nvim_buf_line_count(0)
  local top = math.max(1, math.min($top_line, total))
  local lnum = math.max(1, math.min($cur_line, total))
  local text_w = math.max(1, vim.api.nvim_win_get_width(0) - 6)
  local col = math.max(0, math.min($cur_col, text_w - 1))
  vim.opt.laststatus = 0
  vim.opt.showtabline = 0
  vim.opt.cmdheight = 0
  vim.opt.scrolloff = 0
  vim.opt.sidescrolloff = 0
  vim.opt_local.scrolloff = 0
  vim.opt_local.sidescrolloff = 0
  vim.opt_local.wrap = false
  vim.opt_local.fillchars:append({ eob = " " })
  vim.fn.winrestview({ topline = top, lnum = lnum, col = col, leftcol = 0 })
end
sync_view()
vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", callback = sync_view })
EOF
)

# -i NONE skips ShaDa so temporary scrollback files stay out of oldfiles.
nvim_args=(
  nvim -i NONE
  -c 'set clipboard=unnamedplus'
  -c 'setlocal buftype=nofile bufhidden=wipe noswapfile nowrap number relativenumber signcolumn=no'
  -c "lua $lua_init"
  -c 'nnoremap <buffer> q <Cmd>qa!<CR>'
  -c 'nnoremap <buffer> <C-q> <Cmd>qa!<CR>'
  -c 'inoremap <buffer> <C-q> <Cmd>qa!<CR>'
  "$tmp"
)

tmux display-popup -c "$client" -t "$pane" -d "$pane_path" -E -B \
  -x '#{popup_pane_left}' -y '#{popup_pane_bottom}' -w "$width" -h "$height" \
  "$(printf '%q ' "${nvim_args[@]}")" || true
