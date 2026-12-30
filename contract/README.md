# What the watch and the phones agree on

The watch app, the iPhone app and the Android app talk to each other. What they agree on lives here.

| File | Content |
|---|---|
| [`messages.md`](messages.md) | Every message, key by key, both ways (French) |
| [`cases/`](cases) | The same messages as test cases |
| [`app-ids.json`](app-ids.json) | Application and store ids of the production and beta entries |

- A phone only receives messages from the application ids it listens to. A wrong id fails silently.
- The ids never change: they tie the published app to its updates.
- A change of message starts here, cases included, keeps the older version readable, and bumps `v`. Then each app follows.

## Cases

One file per message, plus `sports.json` for the numbers that name a sport. Each app reads them in
its own tests.

- `message` is what travels, `expected` what the receiver makes of it. `null` means refused whole.
- `writtenByWatch` marks a message the current watch app writes exactly so; `writtenByPhone` one a
  phone must write exactly so. The others are what a receiver must survive: an older version, a
  missing or mistyped field, a figure no outing reaches.
- `source` names the test the case comes from: `ios:Suite.test` in getfoulee/foulee, or
  `garmin:function` here.
- Instants are epoch seconds. `now` is the phone's clock when it reads the message.
- In `snapshot.json`, `dayStart` is `null` when the watch did not say when its day began: the phone's
  own time zone then decides.

The cases leave out what JSON cannot write (NaN, infinity) and how far back a phone keeps an outing,
which is each phone's choice.

The watch's tests are written from the cases, since Monkey C cannot read a JSON file in a test:

```sh
tools/render_contract_tests.py   # after any change in cases/
```

`./build.sh validate` fails when they no longer match, and CI runs them in Garmin's simulator.

## Changing a message

1. Change `messages.md` and the cases here, then the watch.
2. Copy the cases to the iPhone and Android repositories and make them pass there.
   Until then, an issue opened here by the `Contract copies` workflow lists the files that differ.
3. Release the phones first when the watch sends a new version: an older phone refuses it.
