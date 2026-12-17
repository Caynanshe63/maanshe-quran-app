# Prayer notices

A small Cloudflare Worker that wakes the phones at prayer times. It is given
the notice address of a phone and the minutes of its prayer times, nothing else.

Put it on Cloudflare (free plan):
<https://deploy.workers.cloudflare.com/?url=https://github.com/Caynanshe63/maanshe-quran-app/tree/main/server>

Then build the app with its address:
`flutter build web … --dart-define=NOTICE_SERVER=https://….workers.dev`
Without an address the app does not show the switch.

Test: `node test.mjs`
