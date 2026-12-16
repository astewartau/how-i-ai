---
name: bunya-login
description: Log in to UQ's Bunya cluster without a terminal, using the Okta Verify push. Run before any Bunya work when the SSH connection isn't up. Only the main session may use it; agents must not.
---

# Bunya login

1. **Check first:** `~/.local/bin/bunya-connect check`. If it says the master is running, you're done.
2. **Start the login:** `~/.local/bin/bunya-connect`. It prints the Okta prompt, for example `Push code 82 sent`.
3. **Tell the person the number straight away**, on its own line so it's easy to see. If they may not be watching the chat, send a push notification too. Then wait for them to say they've approved it. Never approve anything yourself.
4. **Finish:** `~/.local/bin/bunya-connect ok`. It prints `BUNYA_SOCKET_UP` when the connection is ready. If it doesn't, show the last lines of `~/.cache/bunya-login/ssh.log` and start again from step 2.
5. **Use it:** run commands as `ssh -o BatchMode=yes bunya '...'`; compute nodes (`bun*`), `scp` and `rsync` reuse the same connection. It stays up for about 12 hours.

Follow the person's Bunya guide (`MY-COMPUTERS.md` says where it is) for everything you do once connected. Agents you start must not run `bunya-connect`, `bunya-connect ok`, or kill ssh processes: that drops the connection for every session.

When the Bunya work is finished for the day, close the connection: `ssh -O exit bunya`.
