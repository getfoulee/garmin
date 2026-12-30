import Toybox.Application.Storage;
import Toybox.Communications;
import Toybox.Lang;

//! Messages for the phone that must arrive, not just be tried once: a session
//! summary (ADR 0009, D2), the end of a session (D7), a glass of water (D8). Each waits in Storage
//! until a transmit of it completes, oldest first, so a phone out of range or
//! an app closed in between loses nothing. The snapshot stays out of it: it is
//! a whole state, and the next one replaces it.
(:background)
module Outbox {

    const KEY_MESSAGES = "outbox";

    //! The queue's weight in memory at most, about: the background service
    //! loads it whole, in a pool of some 30 KB that holds its code too, and a
    //! service that runs out of memory never sends anything again
    //! (foulee#782).
    const MAX_BYTES = 8192;

    //! What a message weighs in memory, rounded up: its key and its value,
    //! then each number of its route.
    const BYTES_PER_KEY = 45;
    const BYTES_PER_ROUTE_NUMBER = 5;

    const KEY_ROUTE = "route";

    //! The keys that tell two messages of a type apart: a summary's start, a
    //! session state's instant, a glass's id.
    const IDENTITY_KEYS = ["t", "start", "sent", "id"] as Array<String>;

    //! What the outbox holds: a message dictionary, its route included.
    typedef Message as Dictionary<String, Number or String or Array<Number>>;

    function enqueue(message as Message) as Void {
        var messages = load();
        messages.add(message);
        store(fit(messages));
    }

    //! Brings a queue an older version let grow back within `MAX_BYTES`. The
    //! open app does it: the background service could not load such a queue.
    function shrink() as Void {
        var messages = load();
        if (weight(messages) > MAX_BYTES) {
            store(fit(messages));
        }
    }

    //! The message to send next, or null when everything got through.
    function peek() as Message? {
        var messages = load();
        return messages.size() > 0 ? messages[0] : null;
    }

    //! Drops `sent`, once the phone has it: looked for, since the open app and
    //! the background service can both be sending, and either may have dropped
    //! it already. False when the queue could not be written: sending on would
    //! repeat the same message for ever.
    function drop(sent as Message) as Boolean {
        var messages = load();
        for (var i = 0; i < messages.size(); i += 1) {
            if (isSame(messages[i], sent)) {
                messages.remove(messages[i]);
                return write(messages);
            }
        }
        return true;
    }

    function isSame(one as Message, other as Message) as Boolean {
        for (var i = 0; i < IDENTITY_KEYS.size(); i += 1) {
            var value = one.get(IDENTITY_KEYS[i]) as Object?;
            var expected = other.get(IDENTITY_KEYS[i]) as Object?;
            if (value == null ? expected != null : !value.equals(expected)) {
                return false;
            }
        }
        return true;
    }

    //! `messages` within `MAX_BYTES`. The oldest routes go first: an outing
    //! without its map is still an outing. Then the oldest messages: Garmin
    //! Connect has every session anyway. The newest always stays whole.
    function fit(messages as Array<Message>) as Array<Message> {
        var bytes = weight(messages);
        var last = messages.size() - 1;
        for (var i = 0; i < last && bytes > MAX_BYTES; i += 1) {
            bytes -= routeWeight(messages[i]);
            if (messages[i].hasKey(KEY_ROUTE)) {
                messages[i].put(KEY_ROUTE, [] as Array<Number>);
            }
        }
        var first = 0;
        while (first < last && bytes > MAX_BYTES) {
            bytes -= messageWeight(messages[first]);
            first += 1;
        }
        return first > 0 ? messages.slice(first, null) : messages;
    }

    function weight(messages as Array<Message>) as Number {
        var bytes = 0;
        for (var i = 0; i < messages.size(); i += 1) {
            bytes += messageWeight(messages[i]);
        }
        return bytes;
    }

    function messageWeight(message as Message) as Number {
        return message.size() * BYTES_PER_KEY + routeWeight(message);
    }

    function routeWeight(message as Message) as Number {
        var route = message.get(KEY_ROUTE);
        return route instanceof Lang.Array ? route.size() * BYTES_PER_ROUTE_NUMBER : 0;
    }

    //! Writes `messages`, without the oldest ones when Storage is full: the
    //! newest, the session that has just ended, is the one worth the room.
    function store(messages as Array<Message>) as Void {
        var kept = messages;
        while (!write(kept) && kept.size() > 1) {
            kept = kept.slice(1, null);
        }
    }

    function write(messages as Array<Message>) as Boolean {
        if (messages.size() == 0) {
            Storage.deleteValue(KEY_MESSAGES);
            return true;
        }
        return SafeStorage.set(KEY_MESSAGES, messages as Storage.ValueType);
    }

    function load() as Array<Message> {
        var stored = Storage.getValue(KEY_MESSAGES);
        if (stored instanceof Lang.Array) {
            return stored as Array<Message>;
        }
        return [] as Array<Message>;
    }
}

//! Sends the outbox, oldest first, then runs `next` once the last transmit
//! completes or the first one fails: the background service goes on to its
//! snapshot, the open app has nothing more to do. Returns false when nothing
//! was sent, `next` then being the caller's to run.
(:background)
function deliverOutbox(next as (Method() as Void)?) as Boolean {
    var message = Outbox.peek();
    if (message == null || !(Toybox has :Communications) || !$.isPhoneReachable()) {
        return false;
    }
    try {
        Communications.transmit(message as Communications.TransmitType, null, new $.OutboxListener(message as Outbox.Message, next));
    } catch (ex) {
        return false;
    }
    return true;
}

(:background)
class OutboxListener extends Communications.ConnectionListener {
    private var _message as Outbox.Message;
    private var _next as (Method() as Void)?;

    function initialize(message as Outbox.Message, next as (Method() as Void)?) {
        ConnectionListener.initialize();
        _message = message;
        _next = next;
    }

    function onComplete() as Void {
        if (!Outbox.drop(_message) || !$.deliverOutbox(_next)) {
            finish();
        }
    }

    function onError() as Void {
        finish();
    }

    private function finish() as Void {
        var next = _next;
        if (next != null) {
            next.invoke();
        }
    }
}
