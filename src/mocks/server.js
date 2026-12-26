import { setupServer } from 'msw/node'
import { handlers } from './handlers'

// This configures a request mocking server with the given request handlers.
// vitest.setup.js starts, resets and closes it.
export const server = setupServer(...handlers)
