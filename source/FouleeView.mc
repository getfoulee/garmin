import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

//! How often the counters are re-read while the view is on screen. Nothing
//! else asks for a redraw: without it, the steps shown are those of the moment
//! the app opened, however far one walks with it open (#470).
const VIEW_REFRESH_MS = 5000;

//! The watch home, like `WatchTodayView` on the Apple Watch (ADR 0009, D4):
//! the streak the phone sent, then today's figures in their Foulée colours,
//! steps and minutes against the phone's goals.
(:typecheck([disableBackgroundCheck, disableGlanceCheck]))
class FouleeView extends WatchUi.View {

    //! Runs only while the view is shown, so it never outlives the screen.
    private var _refresh as Timer.Timer?;

    //! What does not change from one redraw to the next.
    private var _isRound as Boolean = false;
    private var _text as HomeText?;
    private var _sync as Dictionary<String, Number or Boolean or String>?;
    //! The streak alone, or the two lines that say where it comes from.
    private var _streak as String?;
    private var _hint as Array<String> = [] as Array<String>;

    function initialize() {
        View.initialize();
    }

    function onLayout(dc as Dc) as Void {
        _isRound = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
    }

    //! Reads the phone's last state again: when the home shows, and when the
    //! phone sends one with the app open.
    function loadSync() as Void {
        var sync = PhoneSync.load();
        _sync = sync;
        if (sync != null) {
            _streak = HomeFormat.streak(sync["streak"] as Number);
            _hint = [] as Array<String>;
        } else {
            _streak = null;
            _hint = [
                WatchUi.loadResource($.Rez.Strings.SyncHintTop) as String,
                WatchUi.loadResource($.Rez.Strings.SyncHintBottom) as String
            ] as Array<String>;
        }
    }

    function onShow() as Void {
        _text = new $.HomeText();
        loadSync();
        var refresh = new Timer.Timer();
        refresh.start(method(:requestRefresh), $.VIEW_REFRESH_MS, true);
        _refresh = refresh;
    }

    function onHide() as Void {
        var refresh = _refresh;
        if (refresh != null) {
            refresh.stop();
        }
        _refresh = null;
    }

    function requestRefresh() as Void {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var text = _text;
        if (text == null) {
            return;
        }
        var metrics = DailySnapshot.readMetrics($.readActivityInfo());
        var sync = _sync;
        var stepsGoal = sync != null ? sync["stepsGoal"] as Number : 0;
        var minutesGoal = sync != null ? sync["minutesGoal"] as Number : 0;

        var streak = _streak;
        if (streak != null) {
            drawLine(dc, 20, Graphics.FONT_SMALL, MetricPalette.STREAK, streak);
        } else {
            // Never synced: a streak of zero would be a lie, so say where it
            // comes from instead.
            for (var i = 0; i < _hint.size(); i += 1) {
                drawLine(dc, 14 + 10 * i, Graphics.FONT_XTINY, MetricPalette.SECONDARY, _hint[i]);
            }
        }

        var steps = metrics[DailySnapshot.METRIC_STEPS];
        var minutes = metrics[DailySnapshot.METRIC_ACTIVE_MINUTES];
        var stepsLine = text.steps(steps, stepsGoal);
        drawLine(dc, 38, Graphics.FONT_TINY, MetricPalette.STEPS,
            fits(dc, 38, Graphics.FONT_TINY, stepsLine) ? stepsLine : text.steps(steps, 0));
        var minutesLine = text.minutes(minutes, minutesGoal);
        drawLine(dc, 53, Graphics.FONT_TINY, MetricPalette.MINUTES,
            fits(dc, 53, Graphics.FONT_TINY, minutesLine) ? minutesLine : text.minutes(minutes, 0));
        drawLine(dc, 68, Graphics.FONT_TINY, MetricPalette.DISTANCE,
            text.distance(metrics[DailySnapshot.METRIC_DISTANCE_CM]));
        drawLine(dc, 83, Graphics.FONT_TINY, MetricPalette.CALORIES,
            text.calories(metrics[DailySnapshot.METRIC_CALORIES]));
    }

    //! Whether `text` fits the dial at `percent` of the height. A figure that
    //! does not is drawn without its goal.
    private function fits(dc as Dc, percent as Number, font as Graphics.FontType, text as String) as Boolean {
        var height = dc.getHeight();
        var available = HomeFormat.lineWidth(dc.getWidth(), height, height * percent / 100, _isRound) * 90 / 100;
        return dc.getTextWidthInPixels(text, font) <= available;
    }

    //! One centred line at `percent` of the height.
    private function drawLine(
        dc as Dc,
        percent as Number,
        font as Graphics.FontType,
        color as Graphics.ColorType,
        text as String
    ) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * percent / 100, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
