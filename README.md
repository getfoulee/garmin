# Foulée for Garmin

> Move a little, every day.

The Garmin watch app of [Foulée](https://github.com/getfoulee/foulee), the app that helps you keep a
daily activity streak, whatever the sport. It is written in Monkey C for Connect IQ and is
[on the Connect IQ Store](https://apps.garmin.com/apps/8c11aa2c-7fc7-4e3d-8441-b2771626cbc7).

- Shows your streak, your goals and the counters of the day, on the watch and in its glance.
- Starts and records a session from the wrist: walk, run, hike, trail, strength, HIIT, yoga, rowing,
  elliptical, treadmill, pool. The watch records it, Garmin Connect keeps it.
- Sends the day and the session to the phone over Bluetooth, and notes a glass of water.
- Works without the phone, in French and English, in the units of the watch.

No account and no server of ours: the watch talks to your phone only.

## Layout

```
source/      the app, and its unit tests (*Test.mc)
resources*/  texts and icons, by language and by screen
contract/    what the watch and the phones agree on: messages and app ids
store/       Connect IQ Store listing and how to publish
tools/       static checks, device list, icons
docs/        development guide and decisions (French)
```

## Build

```sh
./build.sh validate   # static checks, needs only Python
./build.sh build      # every device of the manifest, needs the Connect IQ SDK
./build.sh run-tests  # unit tests in the simulator, without a screen (Linux, Docker)
```

SDK, developer key, simulator and CI: [docs/DEVELOPPEMENT.md](docs/DEVELOPPEMENT.md).
Publishing: [store/README.md](store/README.md).

## Questions and bugs

On [getfoulee/foulee](https://github.com/getfoulee/foulee/issues), with the iPhone app.

## License

[MIT](LICENSE)
