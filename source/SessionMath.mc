import Toybox.Lang;
import Toybox.Math;

//! The arithmetic of a session, apart from any screen or sensor (ADR 0009,
//! D9): the clock, the pace and the kilometre alert, stated the way the Apple
//! Watch states them (`SessionFormatting.swift`, `WatchWorkoutStore+Pace.swift`).
//! The callers say which units the watch is set to (`DisplayUnits`).
module SessionMath {

    //! Under 50 m a pace is the division amplifying a distance estimate into a
    //! figure that looks precise and is not (#276).
    const PACE_MIN_METERS = 50;

    //! Slower than 99 min/km is a pause someone forgot to end, not a pace.
    //! The limit is a speed: it is the same one when the pace reads per mile.
    const PACE_MAX_SECONDS_PER_KM = 99 * 60;

    //! Live paces are rounded: 5 s/km running, 10 s/km walking (#300), and
    //! the same steps per mile.
    const LIVE_PACE_STEP_RUNNING = 5;
    const LIVE_PACE_STEP_WALKING = 10;

    //! "07:42", or "1:02:05" past the hour.
    function clock(seconds as Number) as String {
        var hours = seconds / 3600;
        var minutes = (seconds % 3600) / 60;
        var rest = seconds % 60;
        if (hours > 0) {
            return Lang.format("$1$:$2$:$3$", [hours, minutes.format("%02d"), rest.format("%02d")]);
        }
        return Lang.format("$1$:$2$", [minutes.format("%02d"), rest.format("%02d")]);
    }

    //! "6'10\"/km" for a whole stretch, "9'55\"/mi" when `miles`, or null when
    //! it says nothing.
    function pace(seconds as Number, meters as Number, miles as Boolean) as String? {
        if (meters < PACE_MIN_METERS || seconds <= 0) {
            return null;
        }
        var secondsPerKm = seconds * 1000 / meters;
        if (secondsPerKm >= PACE_MAX_SECONDS_PER_KM) {
            return null;
        }
        if (miles) {
            return paceText(Math.round(DisplayUnits.secondsPerMile(secondsPerKm.toFloat())).toNumber(), true);
        }
        return paceText(secondsPerKm, false);
    }

    //! The pace of the moment from the watch's current speed (m/s), rounded
    //! to the sport's step, or null standing still.
    function livePace(metersPerSecond as Float?, running as Boolean, miles as Boolean) as String? {
        if (metersPerSecond == null || metersPerSecond <= 0) {
            return null;
        }
        var secondsPerKm = 1000 / metersPerSecond;
        if (secondsPerKm >= PACE_MAX_SECONDS_PER_KM) {
            return null;
        }
        var step = running ? LIVE_PACE_STEP_RUNNING : LIVE_PACE_STEP_WALKING;
        var secondsPerUnit = miles ? DisplayUnits.secondsPerMile(secondsPerKm) : secondsPerKm;
        return paceText((Math.round(secondsPerUnit / step) * step).toNumber(), miles);
    }

    function paceText(secondsPerUnit as Number, miles as Boolean) as String {
        return Lang.format("$1$'$2$\"/$3$", [
            secondsPerUnit / 60, (secondsPerUnit % 60).format("%02d"), miles ? "mi" : "km"
        ]);
    }

    //! The lengths swum over `meters` in a pool of `poolMeters` (#846), as the
    //! watch adds a whole length at each turn: `PoolLength.laps` on the phone.
    function lengths(meters as Number, poolMeters as Float) as Number {
        if (poolMeters <= 0) {
            return 0;
        }
        return Math.round(meters / poolMeters).toNumber();
    }

    //! The kilometre (or mile, a stretch of `splitMeters`) just completed
    //! between two readings of the distance, or 0 when none was. Only the
    //! last boundary counts: a reading that skips two (a GPS jump) alerts
    //! once, for where the wearer actually is.
    function splitCrossed(previousMeters as Number, meters as Number, splitMeters as Float) as Number {
        var before = (previousMeters / splitMeters).toNumber();
        var now = (meters / splitMeters).toNumber();
        return now > before ? now : 0;
    }

    //! "120 m" climbed or descended, "394 ft" when `feet`, or null under a
    //! metre (#536): absent, not "0 m".
    function elevation(meters as Number, feet as Boolean) as String? {
        if (meters < 1) {
            return null;
        }
        return feet ? DisplayUnits.feet(meters) + " ft" : meters + " m";
    }

    //! The steps taken during the session, from the day's counter read at the
    //! start and at the end. The counter restarts at midnight: a session that
    //! crosses it counts the new day's steps only, never a negative figure.
    function stepsBetween(startSteps as Number, endSteps as Number) as Number {
        return endSteps >= startSteps ? endSteps - startSteps : endSteps;
    }
}
