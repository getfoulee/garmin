# What the watch and the phones agree on

The watch app, the iPhone app and the Android app talk to each other. What they agree on lives here.

| File | Content |
|---|---|
| [`messages.md`](messages.md) | Every message, key by key, both ways (French) |
| [`app-ids.json`](app-ids.json) | Application and store ids of the production and beta entries |

- A phone only receives messages from the application ids it listens to. A wrong id fails silently.
- The ids never change: they tie the published app to its updates.
- A change of message starts here, keeps the older version readable, and bumps `v`. Then each app follows.
