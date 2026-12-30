import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;

(:test)
module OutboxFixture {
    //! A summary as heavy as they get: a full route.
    function summary(start as Number) as Outbox.Message {
        var route = [] as Array<Number>;
        for (var i = 0; i < RouteMath.MAX_POINTS * 2; i += 1) {
            route.add(4884000 + i);
        }
        return SessionMessage.summary({
            :startedAt => start, :endedAt => start + 1800, :seconds => 1800, :meters => 2400,
            :ascent => 12, :descent => 15, :steps => 3100, :sport => SportCatalog.RUNNING
        }, route);
    }

    function routeSize(message as Outbox.Message) as Number {
        return (message["route"] as Array<Number>).size();
    }
}

(:test)
function outboxHoldsAWeekAwayFromThePhone(logger as Logger) as Boolean {
    Storage.deleteValue(Outbox.KEY_MESSAGES);
    for (var i = 1; i <= 40; i += 1) {
        Outbox.enqueue(OutboxFixture.summary(i));
    }

    var before = System.getSystemStats().usedMemory;
    var messages = Outbox.load();
    var used = System.getSystemStats().usedMemory - before;
    logger.debug("messages: " + messages.size() + ", estimated: " + Outbox.weight(messages) + ", in memory: " + used);

    Test.assert(Outbox.weight(messages) <= Outbox.MAX_BYTES);
    // The estimate is worth something only if it is not below the truth.
    Test.assertMessage(used <= Outbox.MAX_BYTES, "in memory: " + used);

    var newest = messages[messages.size() - 1];
    Test.assertEqual(newest["start"] as Object, 40);
    Test.assertEqual(OutboxFixture.routeSize(newest), RouteMath.MAX_POINTS * 2);
    // Sessions kept without their map, rather than fewer sessions.
    Test.assertEqual(OutboxFixture.routeSize(messages[0]), 0);
    Test.assertMessage(messages.size() >= 10, "messages: " + messages.size());

    Storage.deleteValue(Outbox.KEY_MESSAGES);
    return true;
}

(:test)
function outboxLeavesALightQueueAlone(logger as Logger) as Boolean {
    var messages = [OutboxFixture.summary(1), WaterMessage.glass(2, 250, 7), OutboxFixture.summary(3)] as Array<Outbox.Message>;
    var kept = Outbox.fit(messages);
    Test.assertEqual(kept.size(), 3);
    Test.assertEqual(OutboxFixture.routeSize(kept[0]), RouteMath.MAX_POINTS * 2);
    return true;
}

(:test)
function outboxShrinksWhatAnOlderVersionLeft(logger as Logger) as Boolean {
    var messages = [] as Array<Outbox.Message>;
    for (var i = 1; i <= 16; i += 1) {
        messages.add(OutboxFixture.summary(i));
    }
    Storage.setValue(Outbox.KEY_MESSAGES, messages as Storage.ValueType);

    Outbox.shrink();

    var kept = Outbox.load();
    Test.assert(Outbox.weight(kept) <= Outbox.MAX_BYTES);
    Test.assertEqual(kept[kept.size() - 1]["start"] as Object, 16);
    Storage.deleteValue(Outbox.KEY_MESSAGES);
    return true;
}

(:test)
function outboxDropsTheMessageSentAndNoOther(logger as Logger) as Boolean {
    Storage.deleteValue(Outbox.KEY_MESSAGES);
    var first = OutboxFixture.summary(1);
    Outbox.enqueue(first);
    Outbox.enqueue(WaterMessage.glass(2, 250, 7));
    Outbox.enqueue(WaterMessage.glass(2, 250, 8));

    Test.assert(Outbox.drop(first));
    Test.assertEqual(Outbox.load().size(), 2);
    // Sent twice, by the open app and by the background service.
    Test.assert(Outbox.drop(first));
    Test.assertEqual(Outbox.load().size(), 2);

    Test.assert(Outbox.drop(WaterMessage.glass(2, 250, 8)));
    Test.assertEqual((Outbox.peek() as Outbox.Message)["id"] as Object, "2-7");
    Test.assert(Outbox.drop(WaterMessage.glass(2, 250, 7)));
    Test.assert(Outbox.peek() == null);
    return true;
}

(:test)
function outboxSurvivesAFullStorage(logger as Logger) as Boolean {
    Storage.deleteValue(Outbox.KEY_MESSAGES);
    var filler = [] as Array<Number>;
    for (var i = 0; i < 1000; i += 1) {
        filler.add(i);
    }
    var written = 0;
    while (written < 200 && SafeStorage.set("filler" + written, filler as Storage.ValueType)) {
        written += 1;
    }
    logger.debug("fillers: " + written);

    // Would throw, and close the app, without SafeStorage.
    Outbox.enqueue(OutboxFixture.summary(1));
    Outbox.enqueue(OutboxFixture.summary(2));
    var kept = Outbox.load().size();

    for (var i = 0; i < written; i += 1) {
        Storage.deleteValue("filler" + i);
    }
    Storage.deleteValue(Outbox.KEY_MESSAGES);
    Test.assertMessage(written < 200, "Storage never filled up");
    logger.debug("kept: " + kept);
    return true;
}
