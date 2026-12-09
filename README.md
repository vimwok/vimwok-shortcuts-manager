# Shortcuts manager for Neovim

The manager registers key bindings from a profile and reports the effective bindings for its command palette and reference. Entries supply a key, a callback or command, an English description, optional modes and optional `uk` and `id` fields. A stable action ID allows a string override for the key or `false` to omit the key.

Call `require("nvim_shortcuts_manager").apply(entries, overrides)` to register the mappings. Its result includes entries whose keys were skipped because of conflicts. The Ukrainian layout is available through `require("nvim_shortcuts_manager.langmap").setup("mac")` or `setup("windows")`.

The floating keyboard reference uses the modal layout from nvim-editor-core.

<!-- package-keys -->
## Developer profile shortcuts

`<leader>` is Space.

| Key | Mode | Action |
| --- | --- | --- |
| `<leader><leader>` | n | Search commands |
| `<leader>?` | n | Browse key groups |
| `<leader>h` | n | Keyboard reference |

#### Keyboard reference (Space h)

| Key | Mode | Action |
| --- | --- | --- |
| `/` | n | Filter keys and descriptions in both languages; Enter applies |
| `c` | n | Clear the reference filter |
| `e / u` | n | Show English / Ukrainian descriptions |
| `]] / [[` | n | Next / previous section |
| `g/` | n | Native search within the displayed reference; n / N repeat |
| `q / <Esc>` | n | Close the keyboard reference |
| `<CR>` | n | Read only; does not execute the described action |
<!-- /package-keys -->
