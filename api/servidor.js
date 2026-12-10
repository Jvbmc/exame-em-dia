import { createServer } from 'node:http';

import { atender } from './app.js';

const porta = process.env.PORT ?? 3000;
createServer(atender).listen(porta, () => console.log(`API na porta ${porta}`));
