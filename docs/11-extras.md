# Optional extras

*Layer: generic, optional.* Useful if your machines are on Tailscale ([Always on](06-always-on.md)); none of the rest depends on them.

## Web previews

A session on an always-on machine often makes something worth looking at as a page: a docs site before a pull request merges, an interactive result, a review board. `tailscale serve` shows a page served on that machine to your other devices, over HTTPS, at the machine's tailnet name, and to no one else.

- Keep what is served in one fixed folder per preview, inside the project it belongs to: `~/projects/<project>/previews/<name>/`, holding only the built pages (the scripts that build them live in the project's repo). The project's `previews/README.md` lists each preview: its name, the service (systemd unit) that serves it, the port and the URL path. That README sits beside the served folders, never inside one, so the server never publishes it. The layout check accepts `previews/` in a project, and the example config's `WRITE_ALLOWED` covers it.
- Serve each with a small user service on localhost (`python3 -m http.server --bind 127.0.0.1 <port> -d ~/projects/<project>/previews/<name>`), then `tailscale serve --bg --set-path /<name> http://127.0.0.1:<port>`. Proxy mode needs no root.
- Claude tells you the link and waits for your OK (before a merge, say). Previews are tailnet-only: no secrets, and a preview of data whose preset isn't `open access` is storage on every device that can open it, so every device on the tailnet must be one the person does this work on ([Data permissions](12-data-permissions.md)). Stop a preview's service when it is no longer needed.

## A page for passing secrets in

To give Claude a new API key or a login code without pasting it into the chat (where it stays in the transcript), I use a one-time form served the same way:

- Claude starts a tiny local server with a single password field, served through `tailscale serve`, and gives you the link.
- You paste the key into the page in your browser. The server writes it straight into `~/.secrets.env` (mode 600), or hands it to the command waiting for it, then stops.
- Claude never prints or reads back the value; it only checks that the variable is now set.

Ask Claude to build one when you first need it, and keep the script in your private repo.

## Big jobs across many chats

See [Running big pieces of work](10-orchestration.md): a lead chat, worker chats and agents, with the job's state in its own work folder.
