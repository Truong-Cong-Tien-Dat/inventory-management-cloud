import readline from 'node:readline/promises';
import { stdin as input, stdout as output } from 'node:process';
import { hashAdminPassword } from '../src/utils/admin-session.js';

async function readPassword() {
  if (!input.isTTY) {
    const chunks = [];
    for await (const chunk of input) {
      chunks.push(chunk);
    }
    return Buffer.concat(chunks).toString('utf8').replace(/\r?\n$/, '');
  }

  const rl = readline.createInterface({ input, output });
  try {
    const password = await rl.question(
      'Enter admin password to hash (input will echo in terminal): ',
    );
    return password.replace(/\r?\n$/, '');
  } finally {
    rl.close();
  }
}

const password = await readPassword();
if (password.length < 8) {
  console.error('Error: Admin password must be at least 8 characters.');
  process.exit(1);
}

const hash = hashAdminPassword(password);
console.log(hash);
