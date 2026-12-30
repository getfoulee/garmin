import Toybox.Lang;
import Toybox.WatchUi;

//! The words, separators and units of the home, read once when it shows: they
//! only change in the watch's settings, away from the app, and the home
//! redraws every five seconds (foulee#791).
(:typecheck([disableBackgroundCheck, disableGlanceCheck]))
class HomeText {

    private var _thousands as String;
    private var _decimal as String;
    private var _miles as Boolean;
    private var _steps as String;
    private var _minutes as String;
    private var _activeMinutes as String;
    private var _distance as String;
    private var _calories as String;

    function initialize() {
        _thousands = SnapshotFormat.thousandsSeparator();
        _decimal = SnapshotFormat.decimalSeparator();
        _miles = DisplayUnits.milesForDistance();
        _steps = unit($.Rez.Strings.UnitSteps);
        _minutes = unit($.Rez.Strings.UnitMinutes);
        _activeMinutes = unit($.Rez.Strings.UnitActiveMinutes);
        _distance = unit(_miles ? $.Rez.Strings.UnitMiles : $.Rez.Strings.UnitKilometers);
        _calories = unit($.Rez.Strings.UnitCalories);
    }

    //! "8 421 / 10 000 pas", or "8 421 pas" without a goal.
    function steps(value as Number, goal as Number) as String {
        return HomeFormat.progress(value, goal, _thousands) + _steps;
    }

    //! "47 / 30 min", or "47 min d'activité" without a goal.
    function minutes(value as Number, goal as Number) as String {
        return HomeFormat.progress(value, goal, _thousands) + (goal > 0 ? _minutes : _activeMinutes);
    }

    //! "3,4 km", "2.1 mi"
    function distance(centimeters as Number) as String {
        var figure = _miles
            ? DisplayUnits.miles(centimeters, _decimal)
            : SnapshotFormat.kilometers(centimeters, _decimal);
        return figure + _distance;
    }

    //! "1 512 kcal"
    function calories(value as Number) as String {
        return SnapshotFormat.groupDigits(value, _thousands) + _calories;
    }

    private function unit(name as ResourceId) as String {
        return " " + (WatchUi.loadResource(name) as String);
    }
}
