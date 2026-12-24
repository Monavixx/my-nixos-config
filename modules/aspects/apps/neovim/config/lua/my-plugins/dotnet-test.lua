local M = {}

local state = {
    output_buf = nil,
    output_win = nil,
    last_cmd = nil,
    last_cwd = nil,
}

--------------------------------------------------------------------------------
-- Output window
--------------------------------------------------------------------------------

local function open_output()
    if state.output_win and vim.api.nvim_win_is_valid(state.output_win) then
        vim.api.nvim_set_current_win(state.output_win)
        return state.output_buf
    end

    vim.cmd("botright 15split")

    state.output_win = vim.api.nvim_get_current_win()
    state.output_buf = vim.api.nvim_create_buf(false, true)

    vim.api.nvim_win_set_buf(
        state.output_win,
        state.output_buf
    )

    vim.bo[state.output_buf].buftype = "nofile"
    vim.bo[state.output_buf].bufhidden = "wipe"
    vim.bo[state.output_buf].swapfile = false
    vim.bo[state.output_buf].filetype = "dotnet-test"

    vim.keymap.set(
        "n",
        "q",
        "<cmd>close<cr>",
        {
            buffer = state.output_buf,
            silent = true,
        }
    )
    vim.keymap.set(
        "n",
        "<Esc>",
        "<cmd>close<cr>",
        {
            buffer = state.output_buf,
            silent = true,
        }
    )

    return state.output_buf
end


local function show_output(lines)
    local buf = open_output()

    vim.api.nvim_buf_set_lines(
        buf,
        0,
        -1,
        false,
        lines
    )
    vim.api.nvim_win_set_cursor(
        state.output_win,
        {
            vim.api.nvim_buf_line_count(buf),
            0,
        }
    )
end


--------------------------------------------------------------------------------
-- Runner
--------------------------------------------------------------------------------

local function run(cmd, cwd)
    state.last_cmd = cmd
    state.last_cwd = cwd

    show_output({
        "Running:",
        "",
        table.concat(cmd, " "),
        "Directory: " .. cwd,
        "",
        "--------------------------------",
    })

    vim.system(
        cmd,
        {
            cwd = cwd,
            text = true,
        },
        function(result)
            local lines = {}

            if result.stdout then
                vim.list_extend(
                    lines,
                    vim.split(
                        result.stdout,
                        "\n"
                    )
                )
            end

            if result.stderr then
                vim.list_extend(
                    lines,
                    {
                        "",
                        "stderr:",
                        "",
                    }
                )

                vim.list_extend(
                    lines,
                    vim.split(
                        result.stderr,
                        "\n"
                    )
                )
            end


            vim.schedule(function()
                show_output(lines)
            end)
        end
    )
end


--------------------------------------------------------------------------------
-- Project discovery
--------------------------------------------------------------------------------

local function find_matching_file(dir, pattern)
    local found = {}

    for name, _ in vim.fs.dir(dir) do
        if name:match(pattern) then
            local path = vim.fs.joinpath(dir, name)
            local stat = vim.uv.fs_stat(path)

            if stat and stat.type == "file" then
                table.insert(found, path)
            end
        end
    end


    table.sort(found)

    return found[1]
end


local function find_project(path)
    local dir = vim.fs.dirname(
        vim.fs.normalize(path)
    )

    while dir do
        for _, pattern in ipairs({ "%.sln$", "%.csproj$" }) do
            local project = find_matching_file(dir, pattern)

            if project then
                return project
            end
        end


        local parent = vim.fs.dirname(dir)

        if parent == dir then
            break
        end

        dir = parent
    end

    return nil
end


local function resolve_project()
    local bufname = vim.api.nvim_buf_get_name(0)

    if bufname == "" then
        vim.notify(
            "Current buffer has no file",
            vim.log.levels.ERROR
        )
        return nil
    end


    local project = find_project(bufname)

    if not project or vim.fn.filereadable(project) ~= 1 then
        vim.notify(
            "No .sln or .csproj found for current buffer",
            vim.log.levels.ERROR
        )
        return nil
    end


    return project, vim.fs.dirname(project)
end


--------------------------------------------------------------------------------
-- Treesitter helpers
--------------------------------------------------------------------------------

local test_attributes = {
    Fact = true,
    Theory = true,

    Test = true,
    TestCase = true,

    TestMethod = true,
}


local function node_text(node)
    return vim.treesitter.get_node_text(
        node,
        0
    )
end


local function find_parent(node, type)
    while node do
        if node:type() == type then
            return node
        end

        node = node:parent()
    end
end


local function get_namespace(root)
    local function visit(node)
        if node:type() == "namespace_declaration"
            or node:type() == "file_scoped_namespace_declaration"
        then
            local name = node:field("name")[1]

            if name then
                return vim.treesitter.get_node_text(
                    name,
                    0
                )
            end
        end


        for child in node:iter_children() do
            local result = visit(child)

            if result then
                return result
            end
        end
    end

    return visit(root) or ""
end


local function attribute_name(attribute)
    local name = attribute:named_child(0)

    if not name then
        return nil
    end

    return vim.treesitter.get_node_text(name, 0)
end


local function is_test_attribute(name)
    if not name then
        return false
    end

    local short = name:match("([%w_]+)$")

    if not short then
        return false
    end


    if short:sub(-9) == "Attribute" then
        short = short:sub(1, -10)
    end


    return test_attributes[short] == true
end


local function has_test_attribute(method)
    for child in method:iter_children() do
        if child:type() == "attribute_list" then
            for attribute in child:iter_children() do
                if attribute:type() == "attribute"
                    and is_test_attribute(attribute_name(attribute))
                then
                    return true
                end
            end
        end
    end

    return false
end

local function nearest_test()
    local node =
        vim.treesitter.get_node()

    if not node then
        return nil
    end


    local method =
        find_parent(
            node,
            "method_declaration"
        )


    if not method then
        return nil
    end


    if not has_test_attribute(method) then
        return nil
    end


    local name =
        method:field("name")[1]


    local class =
        find_parent(
            method,
            "class_declaration"
        )


    if not class then
        return nil
    end


    local class_name =
        class:field("name")[1]


    local root =
        vim.treesitter.get_parser()
        :parse()[1]
        :root()


    local ns =
        get_namespace(root)


    local parts = {}

    if ns ~= "" then
        table.insert(parts, ns)
    end


    table.insert(
        parts,
        node_text(class_name)
    )

    table.insert(
        parts,
        node_text(name)
    )


    return table.concat(
        parts,
        "."
    )
end


--------------------------------------------------------------------------------
-- Commands
--------------------------------------------------------------------------------

function M.all()
    local project, cwd = resolve_project()

    if not project then
        return
    end

    run({
        "dotnet",
        "test",
        project,
    }, cwd)
end

function M.last()
    if not state.last_cmd or not state.last_cwd then
        vim.notify(
            "No previous test",
            vim.log.levels.WARN
        )

        return
    end


    run(state.last_cmd, state.last_cwd)
end

function M.nearest()
    local test =
        nearest_test()


    if not test then
        vim.notify(
            "No test method found",
            vim.log.levels.ERROR
        )

        return
    end


    local project, cwd = resolve_project()

    if not project then
        return
    end


    run({
        "dotnet",
        "test",
        project,
        "--filter",
        "FullyQualifiedName=" .. test,
    }, cwd)
end

function M.file()
    local parser =
        vim.treesitter.get_parser(0, "c_sharp")

    if not parser then
        vim.notify(
            "C# treesitter parser is not available",
            vim.log.levels.ERROR
        )
        return
    end


    local tree = parser:parse()[1]

    if not tree then
        vim.notify(
            "Failed to parse current buffer",
            vim.log.levels.ERROR
        )
        return
    end


    local root = tree:root()
    local cursor = vim.api.nvim_win_get_cursor(0)
    local row = cursor[1] - 1
    local col = cursor[2]
    local node = root:descendant_for_range(
        row,
        col,
        row,
        col
    )
    local class = find_parent(node, "class_declaration")

    if not class then
        vim.notify(
            "Cursor is not inside a class",
            vim.log.levels.ERROR
        )
        return
    end


    local class_name_node =
        class:field("name")[1]

    if not class_name_node then
        vim.notify(
            "Cannot determine class name",
            vim.log.levels.ERROR
        )
        return
    end


    local class_name =
        vim.treesitter.get_node_text(
            class_name_node,
            0
        )


    local namespace =
        get_namespace(root)


    local filter

    if namespace ~= "" then
        filter =
            namespace .. "." .. class_name
    else
        filter = class_name
    end


    local project, cwd = resolve_project()

    if not project then
        return
    end


    run({
        "dotnet",
        "test",
        project,
        "--filter",
        "FullyQualifiedName~" .. filter,
    }, cwd)
end

function M.setup()
    vim.api.nvim_create_user_command(
        "DotnetTestAll",
        M.all,
        {}
    )

    vim.api.nvim_create_user_command(
        "DotnetTestLast",
        M.last,
        {}
    )

    vim.api.nvim_create_user_command(
        "DotnetTestNearest",
        M.nearest,
        {}
    )
    vim.api.nvim_create_user_command(
        "DotnetTestFile",
        M.file,
        {}
    )
end

return M
