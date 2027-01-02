return function()
  return require('codecompanion.adapters').extend('openai_compatible', {
    schema = {
      model = {
        default = 'Qwen 3.8 27B (Heavy)',
        name = 'qwen3.8:27b',
      },
    },
    env = {
      url = 'http://' .. vim.env.OEDO .. ':' .. vim.env.LLAMA_SWAP_PORT,
      api_key = 'LLAMA_SWAP_API_KEY',
      chat_url = '/v1/chat/completions',
    },
  })
end
