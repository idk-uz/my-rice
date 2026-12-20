// Give app windows and dialogs a small zoom. Leave the dock and pop-ups alone.
(function () {
    function eligible(w, role) {
        return w.visible && !w.skipCloseAnimation && (w.normalWindow || w.dialog)
            && !w.popupWindow && !w.desktopWindow && !w.dock && !effect.isGrabbed(w, role);
    }
    effects.windowAdded.connect(function (w) {
        if (!eligible(w, Effect.WindowAddedGrabRole)) return;
        var scaleTime = animationTime(280);
        if (scaleTime <= 0) return;
        w.myRiceOpening = animate({
            window: w, duration: scaleTime, curve: QEasingCurve.OutCubic,
            animations: [
                {type: Effect.Scale, from: 0.94, to: 1.0},
                {type: Effect.Opacity, from: 0.0, to: 1.0, duration: animationTime(260)}
            ]
        });
    });
    effects.windowClosed.connect(function (w) {
        if (!eligible(w, Effect.WindowClosedGrabRole)) return;
        // If the window closes mid-animation, stop the opening effect first.
        if (w.myRiceOpening) { cancel(w.myRiceOpening); delete w.myRiceOpening; }
        var scaleTime = animationTime(200);
        if (scaleTime <= 0) return;
        animate({
            window: w, duration: scaleTime, curve: QEasingCurve.InCubic,
            animations: [
                {type: Effect.Scale, from: 1.0, to: 0.94},
                {type: Effect.Opacity, from: 1.0, to: 0.0}
            ]
        });
    });
}());
