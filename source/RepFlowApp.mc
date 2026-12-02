import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! RepFlow — your workout, your order.
//!
//! A flexible strength-training watch app: pick any exercise at any time, defer
//! an occupied machine and come back to it, without losing workout state.
//!
//! RepFlow has no glance: a glance is redrawn by the system on its own
//! schedule, and its battery cost bought nothing a workout needed.
class RepFlowApp extends Application.AppBase {

    //! True once getInitialView has run and the app is on screen.
    private var _foreground as Boolean = false;

    public function initialize() {
        AppBase.initialize();
    }

    public function onStart(state as Dictionary?) as Void {
    }

    //! RepFlow's own settings, opened by the watch.
    //!
    //! Whether the watch offers a Settings entry for an app in its list is the
    //! firmware's decision, not the app's — so this cannot be the only way in,
    //! and MENU on the workout picker opens the same menu.
    public function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        var menu = AppSettingsMenu.build();
        return [menu, new AppSettingsDelegate(true, menu)];
    }

    //! Settings changed — either the athlete's, written from the phone, or the
    //! watch's own. Drop every cached answer so the next read picks them up;
    //! nothing else in the app has to know.
    public function onSettingsChanged() as Void {
        Settings.invalidate();
        WatchUi.requestUpdate();
    }

    //! The display dimmed, went off or came back (AMOLED watches). See Power.
    public function onDisplayModeChanged() as Void {
        if (_foreground) {
            AppController.instance().onDisplayModeChanged();
        }
    }

    //! Persist whatever is in progress. The app may be backgrounded at any time.
    public function onStop(state as Dictionary?) as Void {
        if (!_foreground) {
            return;
        }
        AppController.instance().onAppStop();
    }

    public function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        _foreground = true;
        // Anything Hevy has not confirmed gets another try, quietly. The gym
        // case is a phone in a locker: the send fails, the workout stays
        // queued, and the next time the app opens it goes.
        HevySync.sendOldestPending();
        AnalyticsHooks.onAppStart(AppController.now());

        // A simulator build asked to open somewhere else (see DevLaunch).
        var dev = AnalyticsHooks.devView();
        if (dev != null) {
            return dev;
        }
        // An interrupted workout takes priority over the workout picker.
        var restored = SessionRepository.loadActive();
        if (restored != null) {
            AppController.instance().resumeWorkout(restored);
            if (restored.currentExerciseId != null) {
                return [new ExerciseView(), new ExerciseDelegate()];
            }
            return [new WorkoutOverviewView(), new WorkoutOverviewDelegate()];
        }
        var listView = new WorkoutListView();
        return [listView, new WorkoutListDelegate(listView)];
    }
}

//! Convenience accessor used by the views.
function getApp() as RepFlowApp {
    return Application.getApp() as RepFlowApp;
}
