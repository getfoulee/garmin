// Written by tools/render_contract_tests.py from contract/cases. Do not edit.
import Toybox.Lang;
import Toybox.Test;

(:test)
module ContractCheck {
    function same(actual as Object?, expected as Object?) as Boolean {
        if (actual == null || expected == null) {
            return actual == null && expected == null;
        }
        if (expected instanceof Lang.Dictionary) {
            return actual instanceof Lang.Dictionary && sameKeys(actual as Dictionary, expected as Dictionary);
        }
        if (expected instanceof Lang.Array) {
            return actual instanceof Lang.Array && sameItems(actual as Array, expected as Array);
        }
        return expected.equals(actual);
    }

    function sameKeys(actual as Dictionary, expected as Dictionary) as Boolean {
        var keys = expected.keys();
        for (var i = 0; i < keys.size(); i += 1) {
            var key = keys[i] as Object;
            if (!same(actual.get(key) as Object?, expected.get(key) as Object?)) {
                return false;
            }
        }
        return actual.size() == expected.size();
    }

    function sameItems(actual as Array, expected as Array) as Boolean {
        if (actual.size() != expected.size()) {
            return false;
        }
        for (var i = 0; i < expected.size(); i += 1) {
            if (!same(actual[i] as Object?, expected[i] as Object?)) {
                return false;
            }
        }
        return true;
    }
}

(:test)
function contractWritesSnapshot(logger as Logger) as Boolean {
    Test.assertMessage(ContractCheck.same(
        DailySnapshot.makePayload([8432, 631500, 47, 12, 512] as Array<Number>, 1754380800, 1754344800, 7),
        {"t" => "snapshot", "v" => 2, "steps" => 8432, "distanceCm" => 631500, "activeMinutes" => 47, "activeMinutesVigorous" => 12, "calories" => 512, "ts" => 1754380800, "day" => 1754344800, "gen" => 7}
    ), "a full snapshot");
    logger.debug("cases: 1");
    return true;
}

(:test)
function contractWritesSession(logger as Logger) as Boolean {
    Test.assertMessage(ContractCheck.same(
        SessionMessage.state({:startedAt => 1760961660, :endedAt => 1760962200, :seconds => 540, :meters => 900, :steps => 1200, :heartRate => 112, :sport => 1}, false, false),
        {"t" => "session", "v" => 2, "sport" => 1, "subSport" => 0, "sent" => 1760962200, "elapsed" => 540, "distanceM" => 900, "steps" => 1200, "hr" => 112, "paused" => 0, "ended" => 0}
    ), "a session in progress");
    Test.assertMessage(ContractCheck.same(
        SessionMessage.state({:startedAt => 1760961660, :endedAt => 1760962200, :seconds => 540, :meters => 900, :steps => 1200, :heartRate => 112, :sport => 1}, true, false),
        {"t" => "session", "v" => 2, "sport" => 1, "subSport" => 0, "sent" => 1760962200, "elapsed" => 540, "distanceM" => 900, "steps" => 1200, "hr" => 112, "paused" => 1, "ended" => 0}
    ), "a paused session");
    Test.assertMessage(ContractCheck.same(
        SessionMessage.state({:startedAt => 1760961660, :endedAt => 1760962200, :seconds => 540, :meters => 900, :steps => 1200, :heartRate => 112, :sport => 1}, false, true),
        {"t" => "session", "v" => 2, "sport" => 1, "subSport" => 0, "sent" => 1760962200, "elapsed" => 540, "distanceM" => 900, "steps" => 1200, "hr" => 112, "paused" => 0, "ended" => 1}
    ), "an ended session");
    Test.assertMessage(ContractCheck.same(
        SessionMessage.state({:startedAt => 1760961660, :endedAt => 1760962200, :seconds => 540, :meters => 900, :steps => 1200, :heartRate => 112, :sport => 1}, true, true),
        {"t" => "session", "v" => 2, "sport" => 1, "subSport" => 0, "sent" => 1760962200, "elapsed" => 540, "distanceM" => 900, "steps" => 1200, "hr" => 112, "paused" => 1, "ended" => 1}
    ), "ended wins over paused");
    Test.assertMessage(ContractCheck.same(
        SessionMessage.state({:startedAt => 1760961660, :endedAt => 1760962200, :seconds => 540, :meters => 900, :steps => 1200, :heartRate => 0, :sport => 1}, false, false),
        {"t" => "session", "v" => 2, "sport" => 1, "subSport" => 0, "sent" => 1760962200, "elapsed" => 540, "distanceM" => 900, "steps" => 1200, "hr" => 0, "paused" => 0, "ended" => 0}
    ), "a heart rate of zero is none");
    Test.assertMessage(ContractCheck.same(
        SessionMessage.state({:startedAt => 1760961660, :endedAt => 1760962200, :seconds => 540, :meters => 900, :steps => 1200, :heartRate => 112, :sport => 6}, false, false),
        {"t" => "session", "v" => 2, "sport" => 10, "subSport" => 43, "sent" => 1760962200, "elapsed" => 540, "distanceM" => 900, "steps" => 1200, "hr" => 112, "paused" => 0, "ended" => 0}
    ), "the sub-sport tells the sport");
    logger.debug("cases: 6");
    return true;
}

(:test)
function contractWritesSummary(logger as Logger) as Boolean {
    Test.assertMessage(ContractCheck.same(
        SessionMessage.summary({:startedAt => 1760961600, :endedAt => 1760963700, :seconds => 1800, :meters => 2400, :ascent => 120, :descent => 115, :steps => 3100, :sport => 1}, [4884000, 235000, 4884100, 235050] as Array<Number>),
        {"t" => "summary", "v" => 2, "sport" => 1, "subSport" => 0, "start" => 1760961600, "end" => 1760963700, "duration" => 1800, "distanceM" => 2400, "ascentM" => 120, "descentM" => 115, "steps" => 3100, "route" => [4884000, 235000, 4884100, 235050]}
    ), "a whole outing");
    Test.assertMessage(ContractCheck.same(
        SessionMessage.summary({:startedAt => 1760961600, :endedAt => 1760963700, :seconds => 1800, :meters => 2400, :ascent => 120, :descent => 115, :steps => 3100, :sport => 1}, [] as Array<Number>),
        {"t" => "summary", "v" => 2, "sport" => 1, "subSport" => 0, "start" => 1760961600, "end" => 1760963700, "duration" => 1800, "distanceM" => 2400, "ascentM" => 120, "descentM" => 115, "steps" => 3100, "route" => []}
    ), "an outing without a route");
    Test.assertMessage(ContractCheck.same(
        SessionMessage.summary({:startedAt => 1760961600, :endedAt => 1760963700, :seconds => 1800, :meters => 2400, :ascent => 120, :descent => 115, :steps => 3100, :sport => 4}, [4884000, 235000, 4884100, 235050] as Array<Number>),
        {"t" => "summary", "v" => 2, "sport" => 10, "subSport" => 20, "start" => 1760961600, "end" => 1760963700, "duration" => 1800, "distanceM" => 2400, "ascentM" => 120, "descentM" => 115, "steps" => 3100, "route" => [4884000, 235000, 4884100, 235050]}
    ), "the sub-sport tells the sport");
    logger.debug("cases: 3");
    return true;
}

(:test)
function contractWritesWater(logger as Logger) as Boolean {
    Test.assertMessage(ContractCheck.same(
        WaterMessage.glass(1760961600, 250, 42),
        {"t" => "water", "v" => 1, "id" => "1760961600-42", "at" => 1760961600, "ml" => 250}
    ), "a glass");
    logger.debug("cases: 1");
    return true;
}

(:test)
function contractReadsSync(logger as Logger) as Boolean {
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode({"t" => "sync", "v" => 1, "streak" => 12, "minutesGoal" => 30, "stepsGoal" => 8000, "mode" => "both", "water" => true, "waterGoalML" => 2000, "glassML" => 250}),
        {"streak" => 12, "minutesGoal" => 30, "stepsGoal" => 8000, "water" => true, "waterGoalML" => 2000, "glassML" => 250}
    ), "the whole state");
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode({"t" => "sync", "v" => 1, "streak" => 12, "minutesGoal" => 30, "stepsGoal" => 8000, "mode" => "both", "water" => false, "waterGoalML" => 2000, "glassML" => 250}),
        {"streak" => 12, "minutesGoal" => 30, "stepsGoal" => 8000, "water" => false, "waterGoalML" => 2000, "glassML" => 250}
    ), "hydration off");
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode({"t" => "sync", "v" => 1, "minutesGoal" => 30, "stepsGoal" => 8000, "mode" => "both", "water" => true, "waterGoalML" => 2000, "glassML" => 250}),
        {"streak" => 0, "minutesGoal" => 30, "stepsGoal" => 8000, "water" => true, "waterGoalML" => 2000, "glassML" => 250}
    ), "a missing figure is zero");
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode({"t" => "sync", "v" => 1, "streak" => 12, "minutesGoal" => 30, "stepsGoal" => "8000", "mode" => "both", "water" => true, "waterGoalML" => 2000, "glassML" => 250}),
        {"streak" => 12, "minutesGoal" => 30, "stepsGoal" => 0, "water" => true, "waterGoalML" => 2000, "glassML" => 250}
    ), "a figure in letters is zero");
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode({"t" => "sync", "v" => 1, "streak" => -3, "minutesGoal" => 30, "stepsGoal" => 8000, "mode" => "both", "water" => true, "waterGoalML" => 2000, "glassML" => 250}),
        {"streak" => 0, "minutesGoal" => 30, "stepsGoal" => 8000, "water" => true, "waterGoalML" => 2000, "glassML" => 250}
    ), "a negative figure is zero");
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode({"t" => "sync", "v" => 1, "streak" => 12, "minutesGoal" => 30, "stepsGoal" => 8000, "mode" => "both", "water" => 1, "waterGoalML" => 2000, "glassML" => 250}),
        {"streak" => 12, "minutesGoal" => 30, "stepsGoal" => 8000, "water" => false, "waterGoalML" => 2000, "glassML" => 250}
    ), "a number is not a flag");
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode({"t" => "sync", "v" => 2, "streak" => 12, "minutesGoal" => 30, "stepsGoal" => 8000, "mode" => "both", "water" => true, "waterGoalML" => 2000, "glassML" => 250}),
        null
    ), "a newer version is refused");
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode({"t" => "session", "v" => 1, "streak" => 12, "minutesGoal" => 30, "stepsGoal" => 8000, "mode" => "both", "water" => true, "waterGoalML" => 2000, "glassML" => 250}),
        null
    ), "another type is refused");
    Test.assertMessage(ContractCheck.same(
        PhoneSync.decode("sync"),
        null
    ), "a message that is not a dictionary is refused");
    logger.debug("cases: 9");
    return true;
}

(:test)
function contractReadsCommand(logger as Logger) as Boolean {
    Test.assertMessage(ContractCheck.same(
        SessionCommand.isStop({"t" => "command", "v" => 1, "action" => "stop"}),
        true
    ), "stop the session");
    Test.assertMessage(ContractCheck.same(
        SessionCommand.isStop({"t" => "command", "v" => 1, "action" => "pause"}),
        false
    ), "an unknown action is refused");
    Test.assertMessage(ContractCheck.same(
        SessionCommand.isStop({"t" => "command", "v" => 1}),
        false
    ), "no action is refused");
    Test.assertMessage(ContractCheck.same(
        SessionCommand.isStop({"t" => "command", "v" => 2, "action" => "stop"}),
        false
    ), "a newer version is refused");
    Test.assertMessage(ContractCheck.same(
        SessionCommand.isStop({"t" => "sync", "v" => 1, "action" => "stop"}),
        false
    ), "another type is refused");
    Test.assertMessage(ContractCheck.same(
        SessionCommand.isStop("stop"),
        false
    ), "a message that is not a dictionary is refused");
    logger.debug("cases: 6");
    return true;
}

(:test)
function contractNamesSports(logger as Logger) as Boolean {
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[0], SportCatalog.activitySport(0), SportCatalog.activitySubSport(0)],
        ["walking", 11, 0]
    ), "walking");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[1], SportCatalog.activitySport(1), SportCatalog.activitySubSport(1)],
        ["running", 1, 0]
    ), "running");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[2], SportCatalog.activitySport(2), SportCatalog.activitySubSport(2)],
        ["hiking", 17, 0]
    ), "hiking");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[3], SportCatalog.activitySport(3), SportCatalog.activitySubSport(3)],
        ["trailRunning", 1, 3]
    ), "trailRunning");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[4], SportCatalog.activitySport(4), SportCatalog.activitySubSport(4)],
        ["strength", 10, 20]
    ), "strength");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[5], SportCatalog.activitySport(5), SportCatalog.activitySubSport(5)],
        ["hiit", 62, 0]
    ), "hiit");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[6], SportCatalog.activitySport(6), SportCatalog.activitySubSport(6)],
        ["yoga", 10, 43]
    ), "yoga");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[7], SportCatalog.activitySport(7), SportCatalog.activitySubSport(7)],
        ["rowing", 15, 14]
    ), "rowing");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[8], SportCatalog.activitySport(8), SportCatalog.activitySubSport(8)],
        ["elliptical", 4, 15]
    ), "elliptical");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[9], SportCatalog.activitySport(9), SportCatalog.activitySubSport(9)],
        ["indoorRunning", 1, 1]
    ), "indoorRunning");
    Test.assertMessage(ContractCheck.same(
        [SportCatalog.IDS[10], SportCatalog.activitySport(10), SportCatalog.activitySubSport(10)],
        ["poolSwimming", 5, 17]
    ), "poolSwimming");
    Test.assertMessage(ContractCheck.same(
        SportCatalog.COUNT,
        11
    ), "every sport has its case");
    logger.debug("cases: 12");
    return true;
}
