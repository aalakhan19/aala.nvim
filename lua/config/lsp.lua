-- tinymist and ltex_plus are configured in config/typst.lua
require('mason').setup()
vim.lsp.config('*', { capabilities = require('blink.cmp').get_lsp_capabilities() })

-- Java: lombok agent (shipped with mason's jdtls) and JDK 21 for projects; jdtls itself needs JDK 25+ (homebrew openjdk)
vim.env.JDTLS_JVM_ARGS = '-javaagent:' .. vim.fn.stdpath 'data' .. '/mason/share/jdtls/lombok.jar'
vim.lsp.config('jdtls', {
  cmd_env = { JAVA_HOME = '/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home' },
  settings = {
    java = {
      -- name every argument in the inlay hints, not just literals
      inlayHints = { parameterNames = { enabled = 'all' } },
      configuration = {
        runtimes = {
          { name = 'JavaSE-21', path = vim.fn.trim(vim.fn.system '/usr/libexec/java_home -v 21'), default = true },
        },
      },
    },
  },
})
-- multi-module Maven: use the repo root, not the nearest module pom.xml
vim.lsp.config('kotlin_lsp', {
  root_markers = { { 'settings.gradle', 'settings.gradle.kts', 'mvnw', '.git' }, { 'pom.xml', 'build.gradle', 'build.gradle.kts', 'workspace.json' } },
})
vim.lsp.enable { 'lua_ls', 'csharp_ls', 'tinymist', 'gopls', 'clangd', 'kotlin_lsp', 'ltex_plus', 'jdtls' }

-- inline parameter names / types from servers that support them
vim.lsp.inlay_hint.enable()
vim.keymap.set('n', '<leader>ti', function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end, { desc = 'Toggle inlay hints' })

require('blink.cmp').setup {
  keymap = { preset = 'enter' },
  completion = {
    documentation = { auto_show = true },
    -- room for issue/PR titles in the klog_refs source
    menu = { draw = { components = { label = { width = { fill = true, max = 90 } } } } },
  },
  signature = { enabled = true },
  sources = {
    per_filetype = { klog = { 'klog_refs', 'buffer' } },
    providers = { klog_refs = { name = 'Refs', module = 'klog_refs_blink' } },
  },
}
