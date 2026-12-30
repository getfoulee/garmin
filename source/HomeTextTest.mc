import Toybox.Lang;
import Toybox.Test;

//! The home writes its figures exactly as before its units were kept.
(:test)
function homeTextWritesEveryFigure(logger as Logger) as Boolean {
    var text = new HomeText();
    var separator = SnapshotFormat.thousandsSeparator();
    Test.assertEqual(text.steps(8421, 0), SnapshotFormat.steps(8421));
    Test.assert(text.steps(8421, 10000).find(HomeFormat.progress(8421, 10000, separator)) == 0);
    Test.assertEqual(text.minutes(47, 30), HomeFormat.minutes(47, 30));
    Test.assertEqual(text.minutes(47, 0), HomeFormat.minutes(47, 0));
    Test.assertEqual(text.distance(345600), DisplayUnits.distance(345600));
    Test.assert(text.calories(1512).find(SnapshotFormat.groupDigits(1512, separator)) == 0);
    return true;
}
