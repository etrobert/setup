-- Record startup time as early as possible
vim.g.start_time = vim.fn.reltime()

-- Set the leader before any plugin config runs so their `<leader>` maps bind to
-- it. wrapNeovimUnstable emits plugin configs in reverse module-list order, so
-- a `mapleader` assignment inside a plugin can run after another plugin's maps.
vim.g.mapleader = " "

vim.loader.enable()

-- plenary, telescope-ui-select, bufferline and nvim-web-devicons still call the deprecated vim.F.if_nil.
local if_nil_called = false
vim.F.if_nil = function(...)
	if_nil_called = true
	return vim.nonnil(...)
end
vim.defer_fn(function()
	if not if_nil_called then
		vim.notify("No plugin called vim.F.if_nil: remove its shim from init.lua", vim.log.levels.WARN)
	end
end, 10000)

require("vim._core.ui2").enable({ msg = { targets = "msg" } })

vim.cmd.packadd("nvim.undotree")
