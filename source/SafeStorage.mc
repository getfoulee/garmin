import Toybox.Application.Storage;
import Toybox.Lang;

//! Writes that a full Storage refuses rather than crash on. The system throws
//! when a value does not fit, and an exception nobody catches closes the app:
//! at the end of a session, that lost the session (foulee#782). It does not
//! help with a value of tens of kilobytes, which runs out of memory instead,
//! and that nothing catches: what is written must stay small.
//!
//! No test covers a refusal: the simulator never runs out of Storage.
(:background :glance)
module SafeStorage {

    //! Whether `value` was written. The value already there stays otherwise.
    function set(key as String, value as Storage.ValueType) as Boolean {
        try {
            Storage.setValue(key, value);
            return true;
        } catch (ex) {
            return false;
        }
    }
}
