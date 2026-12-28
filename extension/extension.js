// Works around a GNOME Shell bug (seen in 51.1) with app folders of several pages.
//
// While an app is dragged, its folder shows the edges of the pages next to it and
// starts a timer that keeps turning pages. Dragging the app out closes the folder,
// which then stops listening before the drag is over, so nothing cleans up. From
// then on, until the next login, that folder shows parts of two pages at once,
// draws icons over each other, and jumps back whenever you change the page.
//
// So: when a view stops listening to drags, end the drag for it there and then.
import * as AppDisplay from 'resource:///org/gnome/shell/ui/appDisplay.js';
import {Extension, InjectionManager} from 'resource:///org/gnome/shell/extensions/extension.js';

function endDrag(view) {
    view._resetDragPageSwitch(); // the page-turning timer

    const layout = view._appGridLayout;
    if (!layout._showIndicators)
        return;

    // hidePageIndicators(), but at once: a hidden view can't finish an animation.
    const adjustment = layout._pageIndicatorsAdjustment;
    adjustment.remove_transition('value');
    layout._showIndicators = false;
    adjustment.value = 0;
    layout._syncPageIndicators();
    layout._syncPageIndicatorsVisibility(false);
    view._grid.clipToView = true;

    // That only puts back the icons of the current page and the ones beside it.
    for (const item of view.getAllItems())
        item.translationX = 0;
}

export default class AppFolderFix extends Extension {
    enable() {
        // What the app grid and the folders have in common; GNOME doesn't export it.
        const baseAppView = Object.getPrototypeOf(AppDisplay.FolderView.prototype);

        this._injections = new InjectionManager();
        this._injections.overrideMethod(baseAppView, '_disconnectDnD', original => function () {
            original.call(this);
            // Runs when the view is hidden, and once more when it is destroyed (its swipe
            // tracker is gone by then), when only the timer can still be touched.
            if (this._swipeTracker)
                endDrag(this);
            else
                this._resetDragPageSwitch();
        });
    }

    disable() {
        this._injections.clear();
        this._injections = null;
    }
}
