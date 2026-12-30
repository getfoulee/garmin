import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! The end of a saved session, like the Apple Watch's recap: duration, steps,
//! distance, the climb and descent when the watch measured any (#536), and
//! « OK » back to the home. A sport that goes nowhere shows its duration
//! alone (#748).
(:typecheck([disableBackgroundCheck, disableGlanceCheck]))
class SummaryView extends WatchUi.View {

    private var _summary as Dictionary<Symbol, Number>;

    function initialize(summary as Dictionary<Symbol, Number>) {
        View.initialize();
        _summary = summary;
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var width = dc.getWidth();
        var height = dc.getHeight();
        var centered = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var seconds = _summary[:seconds] as Number;
        var steps = _summary[:steps] as Number;
        var meters = _summary[:meters] as Number;
        var feet = DisplayUnits.feetForElevation();
        var ascent = SessionMath.elevation(_summary[:ascent] as Number, feet);
        var descent = SessionMath.elevation(_summary[:descent] as Number, feet);
        var hasElevation = ascent != null || descent != null;
        // One more line when there is a climb: the figures move up to make
        // room, and a flat outing keeps the layout it always had.
        var stepsY = hasElevation ? 52 : 55;
        var distanceY = hasElevation ? 64 : 69;

        dc.setColor(MetricPalette.SECONDARY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 18 / 100, Graphics.FONT_XTINY,
            WatchUi.loadResource($.Rez.Strings.SessionSaved) as String, centered);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 36 / 100, Graphics.FONT_NUMBER_MILD, SessionMath.clock(seconds), centered);
        if (!SportCatalog.hasDistance(_summary[:sport] as Number)) {
            drawDone(dc, centered);
            return;
        }
        // Steps on foot only: a swim's arm strokes are no steps (#846).
        if (SportCatalog.isOnFoot(_summary[:sport] as Number)) {
            dc.setColor(MetricPalette.STEPS, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * stepsY / 100, Graphics.FONT_SMALL, SnapshotFormat.steps(steps), centered);
        }
        dc.setColor(MetricPalette.DISTANCE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * distanceY / 100, Graphics.FONT_SMALL, DisplayUnits.distance(meters * 100), centered);
        if (hasElevation) {
            dc.setColor(MetricPalette.SECONDARY, Graphics.COLOR_TRANSPARENT);
            drawElevation(dc, height * 75 / 100, ascent, descent);
        }
        drawDone(dc, centered);
    }

    //! « ↑ 120 m  ↓ 115 m », as the iPhone's recap writes it, centred at `y`.
    //! The words do not fit a round screen this low. The arrows are drawn: not
    //! every watch's font has them.
    private function drawElevation(dc as Dc, y as Number, ascent as String?, descent as String?) as Void {
        var font = Graphics.FONT_XTINY;
        var arrow = dc.getFontHeight(font) * 2 / 5;
        var width = ascent != null && descent != null ? arrow * 2 : 0;
        if (ascent != null) {
            width += arrow * 3 / 2 + dc.getTextWidthInPixels(ascent, font);
        }
        if (descent != null) {
            width += arrow * 3 / 2 + dc.getTextWidthInPixels(descent, font);
        }
        var x = (dc.getWidth() - width) / 2;
        if (ascent != null) {
            drawChange(dc, x, y, arrow, true, ascent);
            x += arrow * 3 / 2 + dc.getTextWidthInPixels(ascent, font) + arrow * 2;
        }
        if (descent != null) {
            drawChange(dc, x, y, arrow, false, descent);
        }
    }

    //! A triangle of side `arrow`, up or down, then `text`, from `x`.
    private function drawChange(dc as Dc, x as Number, y as Number, arrow as Number, up as Boolean, text as String) as Void {
        var half = arrow / 2;
        var base = up ? y + half : y - half;
        var tip = up ? y - half : y + half;
        dc.fillPolygon([[x, base], [x + arrow, base], [x + half, tip]] as Array<Graphics.Point2D>);
        dc.drawText(x + arrow * 3 / 2, y, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawDone(dc as Dc, centered as Number) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 85 / 100, Graphics.FONT_TINY,
            WatchUi.loadResource($.Rez.Strings.Done) as String, centered);
    }
}

//! « OK » — START, a tap or BACK — returns to the home.
(:typecheck([disableBackgroundCheck, disableGlanceCheck]))
class SummaryDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }
}
