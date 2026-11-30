return {
    "nvim-telescope/telescope.nvim",
    tag = "v0.2.2",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
        { "<leader>ff", function() require("telescope.builtin").find_files() end },
        { "<leader>fg", function() require("telescope.builtin").git_files() end },
        { "<leader>ps", function() require("telescope.builtin").live_grep() end }
    }
}
